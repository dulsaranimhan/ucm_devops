# University Club Management System

UCM combines a React and Vite frontend, a Node.js and Express API, and a MySQL database. Docker Compose runs all three services together.

## Run the full app

1. Install and start Docker Desktop.
2. Copy `.env.example` to `.env` in the project root.
3. Replace both example values with private values. Use a strong MySQL password and a long random JWT secret.
4. Start the services:

   ```sh
   docker compose up -d --build
   ```

5. Open the app at [http://localhost:3000](http://localhost:3000).

The API is also reachable at [http://localhost:5001](http://localhost:5001), and MySQL is published on port `3307` for local database tools. The frontend sends `/api` requests through Nginx to the backend. Compose waits for MySQL and the API to become healthy before starting dependent services.

## Run the frontend in development mode

Keep Docker running and start the database and API with `docker compose up -d database backend`. Then install frontend dependencies and start Vite:

```sh
cd frontend
npm ci
npm run dev
```

Open [http://localhost:5173](http://localhost:5173). Vite forwards API requests to `http://localhost:5001`; set `VITE_PROXY_TARGET` if the backend is at a different address. To run the production-style frontend instead, use the full Compose setup above.

## Useful commands

```sh
docker compose ps                 # service status and health
docker compose logs -f             # follow logs
docker compose logs -f backend     # inspect API startup and database errors
docker compose stop                # stop services; keep database data
docker compose down                # remove containers and network; keep database data
```

MySQL files live in the named `mysql_data` Docker volume and survive `stop` and `down`. `docker compose down -v` deletes that volume and its database contents; use it only when you intentionally want to reset the database.

If a service does not start, check that `.env` exists and contains both required values, then review `docker compose ps` and the service logs. The backend reports missing database or JWT settings before it starts.

Never commit `.env`, database backups, or generated files. Keep `.env.example` as the safe template.
Jenkins auto-build test
new

## Deploy to Azure with Terraform

The `terraform/` folder creates the resource group `ucm-rg`, a virtual network and subnet, a network security group (ports 22, 3000, 5001), a static public IP and an Ubuntu 24.04 VM. On first boot, cloud-init installs Docker, adds 2 GB swap, clones this branch and runs `docker compose up -d --build`.

```sh
az login
mkdir -p ~/terraform-state
ssh-keygen -t rsa -b 4096 -f ~/.ssh/ucm_azure -N "" -C ucm-azure
cd terraform
cp terraform.tfvars.example terraform.tfvars   # add the MySQL password and JWT secret
terraform init -backend-config="path=$HOME/terraform-state/ucm-azure.tfstate"
terraform validate
terraform plan
terraform apply
```

The app is ready at the `app_url` output about 10 minutes after the apply. Run `terraform destroy` when it is no longer needed.

`Jenkinsfile.infra` is the `ucm-infra` Jenkins job. It runs the same Terraform steps with an `ACTION` parameter (`plan`, `apply`, `destroy`) and asks for approval before `apply` or `destroy`. It reads the secrets from the Jenkins credentials `ucm-mysql-root-password` and `ucm-jwt-secret`.

Never commit `terraform.tfvars`, `.terraform/` or `*.tfstate` files.

## Continuous deployment to Azure

After the smoke test, the `ucm-pipeline` Jenkins job pushes `ucm-database`, `ucm-backend` and `ucm-frontend` to Docker Hub (`dulsaranimhan/*`, tags `latest` and the build number). The `Deploy to Azure` stage then connects to the VM over SSH (Jenkins credential `azure-vm-ssh`), copies `deploy/compose.deploy.yaml` to `~/ucm-deploy/compose.yaml`, writes `.env` from the Jenkins secrets, pulls the images for that build number and restarts the app with `docker compose up -d`. `Verify Azure deployment` checks `http://<vm-ip>:5001/health` and `http://<vm-ip>:3000`.
