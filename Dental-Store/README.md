# Dental Store 🦷

A full-stack e-commerce web application for dental supplies, equipment, and instruments. Built with React (Vite, Tailwind CSS, Redux Toolkit) and a PHP/MySQL backend API.

## Features

- **Storefront & Catalog**: Browse products by category, view product specifications, and search items.
- **Shopping Cart & Favorites**: Add items to cart or wishlist with real-time state management via Redux Toolkit.
- **Checkout System**: Streamlined order placement with customer and shipping details.
- **Admin Dashboard**: Manage inventory, products, orders, and customer records.
- **RESTful PHP Backend**: Lightweight API handling database operations and order fulfillment.

## Tech Stack

### Frontend
- **React 19** with **Vite**
- **Tailwind CSS** for styling
- **Redux Toolkit** for global state management
- **React Router** for client-side routing
- **Framer Motion** & **Swiper** for animations and carousels
- **Lucide React** for icons

### Backend & Database
- **PHP** (MySQLi)
- **MySQL / MariaDB** (via XAMPP)

## Getting Started

### 1. Database Setup
1. Start **Apache** and **MySQL** in XAMPP.
2. Open phpMyAdmin or your MySQL client and import `seed.sql` or run the setup script:
   ```bash
   http://localhost/dentalstore/api/setup.php
   ```

### 2. Frontend Installation & Run
```bash
# Install dependencies
npm install

# Start Vite development server
npm run dev
```

### 3. Build for Production
```bash
npm run build
```

## Jenkins pipeline

The repository-root `Jenkinsfile` runs frontend lint/build, scans dependencies
and the frontend/backend container images with Trivy, and pushes the images to
the existing ECR repositories on the `main` branch. Image tags include the
Jenkins build number and source commit.

Configure Jenkins as a Multibranch Pipeline so branch builds and pull requests
can run validation without publishing images. The `dental-store-agent` node
must have the `linux` and `docker` labels, Docker access, AWS CLI v2, and Trivy.
The Ansible `jenkins_agent.yml` playbook installs those tools; the agent's EC2
instance role supplies ECR permissions, so no AWS access keys or Jenkins
credentials are needed for publishing.

The pipeline intentionally does not deploy to EKS. The Jenkins agent is not
currently granted Kubernetes API authorization; use the configured Argo CD
GitOps flow for deployment rather than adding cluster credentials to Jenkins.
