# PixelWise

Neural Network number identifier for handwritten numbers. 
This project serves a Machine Learning model via a FastAPI backend, stores predictions in a PostgreSQL database, and includes a modern vanilla JavaScript frontend with a drawing canvas.

It is designed to be easily deployable to a production VM and securely published to the internet using **Cloudflare Tunnels** (Zero Trust Architecture), ensuring no ports are exposed to the public internet.

## Architecture & Tech Stack

- **Backend:** FastAPI, Python, SQLAlchemy, Uvicorn
- **Database:** PostgreSQL (with `psycopg2`)
- **Frontend:** HTML5, CSS3, Vanilla JavaScript (Canvas API)
- **Security & Rate Limiting:** `slowapi`, Cloudflare WAF, API Keys
- **Deployment:** systemd, bash provisioning scripts, Cloudflare `cloudflared`

---

## 1. Local Development Setup

### Prerequisites
- Python 3.10+
- PostgreSQL installed locally

### Setup Steps
1. **Clone the repository:**
   ```bash
   git clone https://github.com/JTBeuter/pixelwise.git
   cd pixelwise
   ```

2. **Configure Environment:**
   Copy the example environment file and fill in your details:
   ```bash
   cp .env.example .env
   # Edit .env and set DB_PASSWORD and SECRET_API_KEY
   ```

3. **Install Dependencies:**
   ```bash
   python3 -m venv .venv
   source .venv/bin/activate
   pip install -r requirements.txt
   ```

4. **Initialize Database:**
   Ensure PostgreSQL is running and you have created a database/user as specified in your `.env`.
   ```bash
   python init_db.py
   ```

5. **Run the Dev Server:**
   ```bash
   uvicorn app.main:app --reload --port 8000 --host 0.0.0.0
   ```
   Open `http://localhost:8000` in your browser.

---

## 2. Production Deployment (VM)

The project includes an idempotent provisioning script `setup-server.sh`. It automatically installs PostgreSQL, pulls the ML model, creates the database, and installs the application as a `systemd` service.

1. SSH into your Prod VM (e.g., `produser@192.168.56.11`).
2. Clone the repository to `/opt/pixelwise`.
3. Create your `.env` file (never commit this!).
4. Run the setup script:
   ```bash
   bash setup-server.sh
   source .venv/bin/activate
   python init_db.py
   ```
5. Check if the service is running:
   ```bash
   sudo systemctl status pixelwise
   ```

---

## 3. Cloudflare Tunnel Integration (Zero Trust)

To publish the API securely without opening any ports on the VM firewall, we use a Cloudflare Tunnel.

### Step 3.1: Cloudflare Dashboard Configuration
1. Log in to your [Cloudflare Zero Trust Dashboard](https://one.dash.cloudflare.com/).
2. Navigate to **Networks** -> **Tunnels** -> **Create a tunnel**.
3. Choose **Cloudflared** and name your tunnel (e.g., `pixelwise-prod`).
4. Copy the installation **token** provided in the dashboard.
5. Go to the **Public Hostname** tab in the tunnel setup:
   - **Subdomain:** `pixelwise` (or anything you prefer)
   - **Domain:** Select your domain (e.g., `yourdomain.com`)
   - **Service Type:** `HTTP`
   - **URL:** `localhost:8000`
   - Click **Save**.

### Step 3.2: VM Setup via Script
Add your Cloudflare Token to your `.env` file on the Prod VM:
```bash
CLOUDFLARE_TUNNEL_TOKEN="dein-token-hier"
```

Run the automated Cloudflare setup script on the Prod VM:
```bash
cd /opt/pixelwise
chmod +x setup-cloudflare.sh
./setup-cloudflare.sh
```

This will download `cloudflared`, install it, and register it as a native systemd service using your token. 
Your application is now securely available at `https://pixelwise.yourdomain.com`!

---

## 4. Performance & Security Measurement

For academic or benchmarking purposes, a `measure.sh` script is included to compare the latency and security footprint of the direct VM IP versus the Cloudflare Tunnel.

**Usage:**
```bash
# Run this on your local machine (not the prod VM)
chmod +x measure.sh
./measure.sh <PROD_IP> <CLOUDFLARE_DOMAIN>

# Example:
./measure.sh 192.168.56.11 pixelwise.yourdomain.com
```

*Note: The script requires `nmap` and `curl` to be installed on the executing machine.*

---

## API Routes

| Route | Method | Auth Required | Description |
|---|---|---|---|
| `/api/health` | GET | No | Liveness check & model version |
| `/api/results` | GET | No | Last 10 predictions from the DB |
| `/api/classify` | POST | Yes (`X-API-Key`) | Classifies a 28x28 digit, saves to DB |
| `/` | GET | No | Serves the drawing canvas frontend |
| `/api/docs` | GET | No | Swagger UI (FastAPI generated) |
