# Final Project: Spring Boot + MySQL on Kubernetes (Jenkins, Nexus)

A Spring Boot "Hello World" app that reads and writes a MySQL database, built by a Jenkins
pipeline, stored in Nexus, and deployed on Minikube.

GitHub repository: **https://github.com/fnando4l/k8s-final-project**

## Files

| Task | File |
|---|---|
| Spring Boot project | `pom.xml`, `src/`, `Dockerfile`, `mvnw` |
| 1 Jenkins deployment | `jenkins-deployment.yaml` |
| 2 Nexus deployment | `nexus-deployment.yaml` |
| 3 MySQL deployment | `mysql-deployment.yaml` |
| 4 MySQL ConfigMap | `mysql-configmap.yaml` |
| 5 Pipeline | `Jenkinsfile` |
| 6 Web app deployment | `webapp-deployment.yaml` |
| 7 PersistentVolume | `pv.yaml` |
| 8 PersistentVolumeClaim | `pvc.yaml` |
| 9 Services | `service.yaml` |
| 10 Deploy script | `deploy.sh` |

## Prerequisites (macOS, Apple Silicon)

Docker runs through Colima. Jenkins, Nexus and MySQL together need about 6 GB, so give the VM enough:

```bash
minikube delete
colima stop
colima start --cpu 4 --memory 8 --disk 40
```

## One-command deploy (Task 10)

```bash
chmod +x deploy.sh mvnw
./deploy.sh
```

It checks the tools and files, starts Minikube, validates every manifest, builds the web app image
inside Minikube, applies everything, checks that every ConfigMap, Deployment and Service exists,
waits for the pods, and opens port-forwards:

- Jenkins: http://localhost:8080
- Nexus: http://localhost:8081
- Web app: http://localhost:8082

## Apply and verify each file

Apply the files in this order (Task numbers in brackets).

```bash
# [4] ConfigMap
kubectl apply -f mysql-configmap.yaml
kubectl get configmap
kubectl describe configmap mysql-config

# [7] PersistentVolume
kubectl apply -f pv.yaml
kubectl get pv
kubectl describe pv mysql-pv

# [8] PersistentVolumeClaim
kubectl apply -f pvc.yaml
kubectl get pvc
kubectl describe pvc mysql-pvc

# [3] MySQL
kubectl apply -f mysql-deployment.yaml
kubectl get deployment mysql
kubectl get pods -l app=mysql
kubectl logs deployment/mysql | tail -5
kubectl exec deploy/mysql -- sh -c 'mysql -uroot -p$MYSQL_ROOT_PASSWORD -e "SHOW DATABASES;"'

# [1] Jenkins
kubectl apply -f jenkins-deployment.yaml
kubectl get deployment jenkins
kubectl get pods -l app=jenkins
kubectl logs deployment/jenkins | tail -5

# [2] Nexus
kubectl apply -f nexus-deployment.yaml
kubectl get deployment nexus
kubectl get pods -l app=nexus
kubectl logs deployment/nexus | tail -5

# [9] Services
kubectl apply -f service.yaml
kubectl get svc
kubectl describe svc webapp

# [6] Web app (image is built inside Minikube first)
eval "$(minikube docker-env)"
docker build -t hello-webapp:1.0 .
kubectl apply -f webapp-deployment.yaml
kubectl get deployment webapp
kubectl get pods -l app=webapp
kubectl logs deployment/webapp | tail -10
kubectl port-forward svc/webapp 8082:8080      # leave running, then in a new tab:
curl http://localhost:8082/
curl http://localhost:8082/greetings
```

Each service is also reachable with the port-forward pattern
`kubectl port-forward svc/<name> <local-port>:<service-port>`.

## Jenkins and Nexus setup (Task 5)

1. Port-forward both: `kubectl port-forward svc/jenkins 8080:8080` and `kubectl port-forward svc/nexus 8081:8081`.
2. Nexus password: `kubectl exec deploy/nexus -- cat /nexus-data/admin.password`. Sign in at
   http://localhost:8081 as `admin`, finish the wizard and set a new password.
   The `maven-snapshots` repository already exists.
3. Jenkins password: `kubectl exec deploy/jenkins -- cat /var/jenkins_home/secrets/initialAdminPassword`.
   Open http://localhost:8080, install the suggested plugins and create the admin user.
4. In Jenkins add a credential: Manage Jenkins > Credentials > Global > Add Credentials,
   kind "Username with password", ID `nexus-creds`, your Nexus admin user and password.
5. New Item > Pipeline > "Pipeline script from SCM" > Git > your public GitHub URL, branch `*/main`,
   script path `Jenkinsfile`. Click Build Now.
6. In Nexus: Browse > maven-snapshots > `com/example/hello` to see the uploaded JAR.

## Push to GitHub

```bash
git init
git add .
git commit -m "Spring Boot hello world with MySQL, Kubernetes files and Jenkinsfile"
git branch -M main
git remote add origin https://github.com/<your-user>/<your-repo>.git
git push -u origin main
```

## Notes

- The MySQL password is stored in a ConfigMap because the assignment asks for it. In real projects use a Secret.
- Jenkins and Nexus store their data in `emptyDir` volumes, so their settings are lost if their pod is
  deleted. MySQL data survives through the PV and PVC.
- Cleanup: `kubectl delete -f service.yaml -f webapp-deployment.yaml -f nexus-deployment.yaml -f jenkins-deployment.yaml -f mysql-deployment.yaml -f pvc.yaml -f pv.yaml -f mysql-configmap.yaml`
