# 🚀 CI/CD Pipeline Setup Guide — Jenkins + Kubernetes

Complete guide to deploying this Spring Boot application using a Jenkins CI/CD pipeline that builds, containerizes, and deploys to a Kubernetes cluster.

---

##  Prerequisites

### 1. Infrastructure You Need

| Component | Purpose | Options |
|-----------|---------|---------|
| **Jenkins Server** | Runs the pipeline | VM, Docker container, or cloud instance |
| **Kubernetes Cluster** | Hosts the deployed app | Minikube (local), EKS (AWS), GKE (Google), AKS (Azure), or kubeadm |
| **Docker Hub Account** | Stores container images | [hub.docker.com](https://hub.docker.com) — free tier works |
| **GitHub Repository** | Hosts the source code | Push all project files there |

### 2. Software on the Jenkins Server

| Tool | Install Command (Ubuntu/Debian) |
|------|---------------------------------|
| **Java 17** | `sudo apt install openjdk-17-jdk` |
| **Maven 3.x** | `sudo apt install maven` |
| **Docker** | `sudo apt install docker.io && sudo usermod -aG docker jenkins` |
| **kubectl** | `sudo snap install kubectl --classic` |
| **Git** | `sudo apt install git` |

> [!IMPORTANT]
> After installing Docker, add the `jenkins` user to the `docker` group and restart Jenkins:
> ```bash
> sudo usermod -aG docker jenkins
> sudo systemctl restart jenkins
> ```

---

##  Jenkins Plugins to Install

Go to **Manage Jenkins → Plugins → Available plugins** and install:

| Plugin | Purpose |
|--------|---------|
| **Pipeline** | Core pipeline support (usually pre-installed) |
| **Git** | Pulls code from GitHub |
| **Docker Pipeline** | Provides `docker.build()` and `docker.withRegistry()` steps |
| **Kubernetes CLI** | Provides `withKubeConfig()` step |
| **Credentials** | Manages secrets (usually pre-installed) |
| **Timestamps** | Adds timestamps to console output |

After installing, **restart Jenkins**.

---

##  Credentials to Configure in Jenkins

Go to **Manage Jenkins → Credentials → System → Global credentials** and add:

### Credential 1: Docker Hub (ID: `docker-registry-creds`)

| Field | Value |
|-------|-------|
| Kind | **Username with password** |
| Scope | Global |
| Username | Your Docker Hub username |
| Password | Your Docker Hub password or [access token](https://hub.docker.com/settings/security) |
| ID | `docker-registry-creds` |
| Description | Docker Hub credentials |

### Credential 2: Kubeconfig (ID: `kubeconfig-creds`)

| Field | Value |
|-------|-------|
| Kind | **Secret file** |
| Scope | Global |
| File | Upload your `~/.kube/config` file |
| ID | `kubeconfig-creds` |
| Description | Kubernetes cluster config |

> [!TIP]
> To get your kubeconfig file:
> - **Minikube**: `cat ~/.kube/config`
> - **EKS**: `aws eks update-kubeconfig --name <cluster-name>`
> - **GKE**: `gcloud container clusters get-credentials <cluster-name>`
> - **AKS**: `az aks get-credentials --resource-group <rg> --name <cluster>`

---

##  Jenkins Global Tool Configuration

Go to **Manage Jenkins → Tools**:

### Maven Installation
1. Click **Add Maven**
2. **Name**: `Maven-3` ← must match the `tools` block in `Jenkinsfile`
3. Check **Install automatically** → select version 3.9.x

### JDK Installation
1. Click **Add JDK**
2. **Name**: `JDK-17` ← must match the `tools` block in `Jenkinsfile`
3. Check **Install automatically** → add installer for JDK 17

---

##  Values YOU Must Change

### In `Jenkinsfile`

```groovy
// Line 13 — Replace with your Docker Hub username/repo
IMAGE_NAME = 'your-dockerhub-username/your-app'
// Examples:
//   IMAGE_NAME = 'harshuser/my-java-app'
//   IMAGE_NAME = 'myorg/backend-service'
```

The credential IDs (`docker-registry-creds` and `kubeconfig-creds`) must match the IDs you set when creating credentials in Jenkins. If you used different IDs, update lines 10-11.

### In `Jenkinsfile` tools block

```groovy
tools {
    maven 'Maven-3'   // Must match Jenkins → Tools → Maven name
    jdk 'JDK-17'      // Must match Jenkins → Tools → JDK name
}
```

### In `k8s/deployment.yaml`

If your Docker Hub repo is **private**, uncomment the `imagePullSecrets` section and create the secret:

```bash
kubectl create secret docker-registry dockerhub-secret \
  --docker-username=YOUR_USERNAME \
  --docker-password=YOUR_PASSWORD \
  --docker-email=YOUR_EMAIL
```

---

##  Creating the Jenkins Pipeline Job

1. Go to **Jenkins Dashboard → New Item**
2. Enter a name (e.g., `my-app-pipeline`)
3. Select **Pipeline** → click OK
4. In the configuration page:

### Pipeline Section
| Field | Value |
|-------|-------|
| Definition | **Pipeline script from SCM** |
| SCM | **Git** |
| Repository URL | `https://github.com/YOUR_USERNAME/YOUR_REPO.git` |
| Credentials | Add your GitHub credentials if repo is private |
| Branch | `*/main` (or `*/master`) |
| Script Path | `Jenkinsfile` |

5. Click **Save**

### Optional: Automatic Triggers
- **Poll SCM**: Set schedule like `H/5 * * * *` (every 5 minutes)
- **GitHub Webhook**: Add `http://YOUR_JENKINS_URL/github-webhook/` in your GitHub repo → Settings → Webhooks

---

##  Running the Pipeline

1. **Push all files to GitHub**:
   ```bash
   git add .
   git commit -m "Add CI/CD pipeline files"
   git push origin main
   ```

2. **Trigger the build**: Go to your Jenkins job → click **Build Now**

3. **Monitor**: Click on the build number → **Console Output** to watch the pipeline

### Expected Pipeline Flow

```
Checkout → Build JAR → Docker Build → Docker Push → Deploy to K8s
  (~10s)     (~45s)      (~80s)         (~30s)        (~60s)
```

---

##  Verifying the Deployment

After the pipeline succeeds:

```bash
# Check pods are running
kubectl get pods -l app=my-app

# Check the service and get the external IP
kubectl get svc my-app-service

# Test the app (replace EXTERNAL_IP with the LoadBalancer IP)
curl http://EXTERNAL_IP

# Expected output: "Hello from the Jenkins CI/CD Pipeline!"
```

> [!NOTE]
> **Minikube users**: LoadBalancer IPs won't work by default. Use:
> ```bash
> minikube service my-app-service --url
> ```

---

##  Troubleshooting

| Problem | Solution |
|---------|----------|
| `docker: permission denied` | Run `sudo usermod -aG docker jenkins` and restart Jenkins |
| `mvn: command not found` | Ensure Maven name in `tools {}` matches Jenkins → Tools config |
| `kubectl: connection refused` | Verify kubeconfig credentials are set correctly in Jenkins |
| `ImagePullBackOff` | Check image name is correct and Docker Hub credentials work |
| `sed` not replacing | Pipeline runs `git checkout -- k8s/deployment.yaml` before sed to reset the file |
| Build hangs forever | Pipeline has a 15-minute timeout — check network/Docker daemon |
| `Pods CrashLoopBackOff` | Check logs: `kubectl logs -l app=my-app` — likely a Java startup error |

---

##  Project File Structure

```
CICD/
├── Jenkinsfile              ← Pipeline definition (edit IMAGE_NAME here)
├── Dockerfile               ← Container image recipe
├── pom.xml                  ← Maven build config
├── SETUP_GUIDE.md           ← This guide
├── k8s/
│   └── deployment.yaml      ← Kubernetes Deployment + Service
└── src/
    └── main/java/com/example/demo/
        └── DemoApplication.java  ← Spring Boot application
```
