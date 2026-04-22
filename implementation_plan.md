# Jenkins + Kubernetes CI/CD Pipeline — Implementation Plan

A Spring Boot Java app needs a fully working CI/CD pipeline: GitHub → Jenkins → Docker Hub → Kubernetes. The code is mostly in place but needs several improvements for production readiness.

## Proposed Changes

### Jenkinsfile Improvements

#### [MODIFY] [Jenkinsfile](file:///c:/Users/harsh/OneDrive/Desktop/CICD/Jenkinsfile)

1. **Add `tools` block** — declare Maven and JDK so Jenkins auto-installs them on the agent.
2. **Add `failure` post action** — send a clear error message if any stage fails.
3. **Add `success` post action** — confirm the deployment completed.
4. **Add a timeout wrapper** — prevent hung builds from running forever.
5. **Improve `sed` usage** — checkout a fresh copy of the YAML each deploy (current `sed -i` modifies the workspace file permanently, breaking re-runs).

---

### Dockerfile Improvements

#### [MODIFY] [Dockerfile](file:///c:/Users/harsh/OneDrive/Desktop/CICD/Dockerfile)

1. **Add a non-root user** — run the container as an unprivileged user for security.
2. **Add a `HEALTHCHECK`** — let Docker/K8s know the app is healthy.

---

### Kubernetes Manifest Improvements

#### [MODIFY] [deployment.yaml](file:///c:/Users/harsh/OneDrive/Desktop/CICD/k8s/deployment.yaml)

1. **Add `imagePullPolicy: Always`** — ensures the latest tagged image is always pulled.
2. **Add `imagePullSecrets`** — needed if your Docker Hub repo is private.

---

### New File — Setup & Prerequisites Guide

#### [NEW] [SETUP_GUIDE.md](file:///c:/Users/harsh/OneDrive/Desktop/CICD/SETUP_GUIDE.md)

A comprehensive markdown guide covering:
- All prerequisites (Jenkins, Docker, kubectl, Kubernetes cluster, etc.)
- Jenkins plugin installation list
- How to configure credentials in Jenkins (Docker Hub & kubeconfig)
- How to create the Jenkins Pipeline job
- What values the user must change in each file
- Troubleshooting tips

## Verification Plan

### Manual Verification
Since this is an infrastructure/DevOps project, there are no unit tests to run locally. Verification is done by the user after deploying:

1. **Push files to GitHub** — push all updated files to your GitHub repository.
2. **Trigger Jenkins build** — the pipeline should start automatically (or trigger manually).
3. **Check Jenkins console output** — each stage should print its status message and succeed.
4. **Verify Docker Hub** — confirm the image appears in your Docker Hub repository.
5. **Verify Kubernetes** — run `kubectl get pods` and `kubectl get svc` to confirm the app is running.
6. **Access the app** — hit the LoadBalancer IP on port 80 and expect `Hello from the Jenkins CI/CD Pipeline!`.
