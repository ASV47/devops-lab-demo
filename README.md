# devops-lab-demo

A small, self-contained lab that provisions a bit of AWS with Terraform and runs a workload on
Kubernetes. It exists to show the two tools working end to end, and to have something I can
explain line by line in an interview.

**This is a learning lab.** It is not production infrastructure, it is not a client project, and
nothing here is meant to be reused as a template for real systems. It is deliberately small so
the whole thing can be read in a few minutes.

## What it demonstrates

**Terraform (`terraform/`)**

- A private S3 bucket with versioning on, default AES256 encryption, and all public access
  blocked.
- An IAM role whose trust policy lets EC2 assume it, with a custom policy that allows listing and
  reading/writing objects in *that one bucket* and nothing else.
- The role attached to an instance profile, which is the piece an EC2 instance actually needs.
- Variables with defaults, a `terraform.tfvars.example`, outputs, and provider version pinning.
- A bucket name derived from the AWS account ID when none is given, because S3 bucket names are
  globally unique.

**Kubernetes (`k8s/`)**

- A `Namespace` for the lab.
- A `Deployment` running two replicas of an unprivileged Nginx image, serving a page that comes
  from a `ConfigMap` mounted as a file.
- Readiness and liveness probes against the HTTP port, so you can watch a pod become Ready.
- CPU and memory requests and limits.
- A `ClusterIP` `Service` that selects the pods by label.
- A `kustomization.yaml`, so the whole set applies with one command.

## Layout

```
terraform/
  versions.tf               # terraform + provider versions, provider block, default tags
  variables.tf              # aws_region, bucket_name, project_name
  main.tf                   # bucket, versioning, encryption, public access block, IAM role + policy
  outputs.tf                # bucket name/arn, role arn, instance profile, a test command
  terraform.tfvars.example  # copy to terraform.tfvars to override defaults
k8s/
  namespace.yaml
  configmap.yaml            # the HTML page the pods serve
  deployment.yaml           # 2 replicas, probes, resources, non-root
  service.yaml              # ClusterIP on port 80 -> container port 8080
  kustomization.yaml        # kubectl apply -k k8s/
```

## Prerequisites

- Terraform 1.5 or newer
- AWS CLI v2, with credentials configured (`aws configure`) for an account you are allowed to
  create resources in
- `kubectl`
- A local cluster: [kind](https://kind.sigs.k8s.io/) or
  [minikube](https://minikube.sigs.k8s.io/) both work

## Part 1: Terraform

```bash
cd terraform
terraform init
terraform plan
terraform apply
```

`terraform apply` prints the outputs. To prove the bucket is real:

```bash
aws s3 ls s3://$(terraform output -raw bucket_name)
```

Try it with a non-default name or region:

```bash
cp terraform.tfvars.example terraform.tfvars
# edit it, then plan again
terraform plan
```

To remove everything it created:

```bash
terraform destroy
```

The bucket has no `force_destroy`, so if you upload a test object it has to be deleted (or the
bucket emptied) before `destroy` will succeed. That is intentional: the plan should not quietly
throw away data.

## Part 2: Kubernetes

Create a local cluster (kind shown here; `minikube start` works the same way):

```bash
kind create cluster --name devops-lab
```

Apply the manifests:

```bash
kubectl apply -k k8s/
kubectl -n devops-lab-demo get pods,svc -w
```

Two pods should reach `Running` and `1/1 Ready`. Then reach the Service from your machine:

```bash
kubectl -n devops-lab-demo port-forward svc/demo-web 8080:80
```

Open <http://localhost:8080> in a browser. You should see the page from the ConfigMap.

Things worth looking at:

```bash
kubectl -n devops-lab-demo describe deployment demo-web   # probes, resources, events
kubectl -n devops-lab-demo get endpoints demo-web         # the Service actually has pods behind it
kubectl -n devops-lab-demo rollout restart deployment/demo-web
kubectl -n devops-lab-demo rollout status deployment/demo-web
```

Edit the HTML in `k8s/configmap.yaml`, re-apply, and restart the deployment to see the change:

```bash
kubectl apply -k k8s/
kubectl -n devops-lab-demo rollout restart deployment/demo-web
```

Clean up:

```bash
kubectl delete -k k8s/
kind delete cluster --name devops-lab
```

## Cost

The AWS side is an empty S3 bucket and an IAM role, so it costs effectively nothing while it
sits there, but it is still real infrastructure in your account. Run `terraform destroy` when you
are finished. The Kubernetes side runs locally and costs nothing.

## What it deliberately does not do

- No remote Terraform state and no state locking. Local state only, which is fine for one person
  on a laptop and wrong for a team.
- No Terraform modules. Everything is in one flat directory so it can be read top to bottom.
- No EKS cluster, no VPC, no networking. A managed cluster is a bigger, slower, more expensive
  exercise than this lab needs.
- No Ingress, TLS, cert-manager, autoscaling, NetworkPolicies, or Helm chart. Those are the next
  things to add if this grows.
- No CI pipeline here. `terraform fmt -check` and `terraform validate` are the checks worth
  running by hand before committing.
