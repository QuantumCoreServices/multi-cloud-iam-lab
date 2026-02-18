# Enterprise Identity Providers Guide

## Keycloak, Okta, and PAM Solutions

---

## Overview

This guide covers enterprise identity providers and Privileged Access Management (PAM) solutions commonly used alongside or as alternatives to cloud-native IAM.

---

## Identity Provider Comparison

```
┌─────────────────────────────────────────────────────────────────────────────┐
│                    ENTERPRISE IDENTITY LANDSCAPE                             │
└─────────────────────────────────────────────────────────────────────────────┘

┌─────────────────┐  ┌─────────────────┐  ┌─────────────────┐
│    KEYCLOAK     │  │      OKTA       │  │   AZURE AD      │
│  (Open Source)  │  │    (SaaS)       │  │   (Microsoft)   │
├─────────────────┤  ├─────────────────┤  ├─────────────────┤
│ • Self-hosted   │  │ • Cloud-hosted  │  │ • Cloud-native  │
│ • Full control  │  │ • Enterprise    │  │ • M365 integrated│
│ • SAML/OIDC     │  │ • Workforce +   │  │ • Hybrid support│
│ • Federation    │  │   Customer IAM  │  │ • Conditional   │
│ • User mgmt     │  │ • MFA built-in  │  │   Access        │
└────────┬────────┘  └────────┬────────┘  └────────┬────────┘
         │                    │                    │
         └────────────────────┼────────────────────┘
                              │
                              ▼
              ┌───────────────────────────────┐
              │      APPLICATIONS & CLOUDS    │
              │                               │
              │  AWS │ Azure │ GCP │ On-Prem │
              └───────────────────────────────┘
```

---

# Keycloak

## Overview

Keycloak is an open-source Identity and Access Management solution. It provides SSO, identity brokering, user federation, and fine-grained authorization.

## Architecture

```
┌─────────────────────────────────────────────────────────────┐
│                      KEYCLOAK                                │
├─────────────────────────────────────────────────────────────┤
│                                                              │
│  ┌─────────────┐    ┌─────────────┐    ┌─────────────┐     │
│  │   REALMS    │    │   CLIENTS   │    │    USERS    │     │
│  │             │    │             │    │             │     │
│  │ • Master    │    │ • OIDC      │    │ • Local     │     │
│  │ • Production│    │ • SAML      │    │ • Federated │     │
│  │ • Dev       │    │             │    │ • LDAP      │     │
│  └─────────────┘    └─────────────┘    └─────────────┘     │
│                                                              │
│  ┌─────────────────────────────────────────────────────┐   │
│  │              IDENTITY BROKERING                      │   │
│  │  • Social Login (Google, GitHub, Facebook)          │   │
│  │  • Enterprise IdP (SAML, OIDC)                      │   │
│  │  • LDAP/Active Directory                            │   │
│  └─────────────────────────────────────────────────────┘   │
│                                                              │
└─────────────────────────────────────────────────────────────┘
```

## Key Features

| Feature | Description |
|---------|-------------|
| **SSO** | Single Sign-On across applications |
| **Identity Brokering** | Federate with external IdPs |
| **User Federation** | Connect to LDAP/AD |
| **Authorization Services** | Fine-grained permissions |
| **Admin Console** | Web-based management |
| **Account Management** | Self-service user portal |

## Docker Deployment

```yaml
# docker-compose.yml
version: '3.8'

services:
  keycloak:
    image: quay.io/keycloak/keycloak:latest
    environment:
      KEYCLOAK_ADMIN: admin
      KEYCLOAK_ADMIN_PASSWORD: ${KEYCLOAK_ADMIN_PASSWORD}
      KC_DB: postgres
      KC_DB_URL: jdbc:postgresql://postgres:5432/keycloak
      KC_DB_USERNAME: keycloak
      KC_DB_PASSWORD: ${DB_PASSWORD}
    command: start-dev
    ports:
      - "8080:8080"
    depends_on:
      - postgres

  postgres:
    image: postgres:15
    environment:
      POSTGRES_DB: keycloak
      POSTGRES_USER: keycloak
      POSTGRES_PASSWORD: ${DB_PASSWORD}
    volumes:
      - postgres_data:/var/lib/postgresql/data

volumes:
  postgres_data:
```

## OIDC Client Configuration

```json
{
  "clientId": "my-application",
  "name": "My Application",
  "protocol": "openid-connect",
  "publicClient": false,
  "secret": "client-secret-here",
  "redirectUris": [
    "https://myapp.example.com/callback"
  ],
  "webOrigins": [
    "https://myapp.example.com"
  ],
  "standardFlowEnabled": true,
  "directAccessGrantsEnabled": false,
  "serviceAccountsEnabled": true
}
```

## SAML Integration with AWS

```xml
<!-- AWS SAML Provider Configuration -->
<EntityDescriptor entityID="https://keycloak.example.com/realms/production">
  <IDPSSODescriptor>
    <SingleSignOnService
      Binding="urn:oasis:names:tc:SAML:2.0:bindings:HTTP-POST"
      Location="https://keycloak.example.com/realms/production/protocol/saml"/>
  </IDPSSODescriptor>
</EntityDescriptor>
```

---

# Okta

## Overview

Okta is a cloud-based identity management platform providing workforce and customer identity solutions.

## Architecture

```
┌─────────────────────────────────────────────────────────────┐
│                         OKTA                                 │
├─────────────────────────────────────────────────────────────┤
│                                                              │
│  ┌───────────────────┐    ┌───────────────────┐            │
│  │  WORKFORCE IAM    │    │   CUSTOMER IAM    │            │
│  │                   │    │                   │            │
│  │ • SSO             │    │ • Auth0           │            │
│  │ • MFA             │    │ • Social Login    │            │
│  │ • Lifecycle Mgmt  │    │ • Passwordless    │            │
│  │ • Universal Dir   │    │ • Customizable    │            │
│  └───────────────────┘    └───────────────────┘            │
│                                                              │
│  ┌─────────────────────────────────────────────────────┐   │
│  │                   INTEGRATIONS                       │   │
│  │  • 7000+ pre-built app integrations                 │   │
│  │  • SCIM provisioning                                │   │
│  │  • AD/LDAP agents                                   │   │
│  │  • API Access Management                            │   │
│  └─────────────────────────────────────────────────────┘   │
│                                                              │
└─────────────────────────────────────────────────────────────┘
```

## Key Features

| Feature | Description |
|---------|-------------|
| **Universal Directory** | Centralized user store |
| **Single Sign-On** | SAML, OIDC, WS-Fed |
| **Adaptive MFA** | Risk-based authentication |
| **Lifecycle Management** | Automated provisioning |
| **API Access Management** | OAuth 2.0 authorization server |
| **Advanced Server Access** | SSH/RDP access management |

## AWS Integration

```hcl
# Terraform: Configure Okta as AWS SAML provider

resource "aws_iam_saml_provider" "okta" {
  name                   = "Okta"
  saml_metadata_document = file("okta-metadata.xml")
}

resource "aws_iam_role" "okta_admin" {
  name = "Okta-Admin-Role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Principal = {
          Federated = aws_iam_saml_provider.okta.arn
        }
        Action = "sts:AssumeRoleWithSAML"
        Condition = {
          StringEquals = {
            "SAML:aud" = "https://signin.aws.amazon.com/saml"
          }
        }
      }
    ]
  })
}
```

## Okta API Example (Python)

```python
import requests

OKTA_DOMAIN = "your-org.okta.com"
API_TOKEN = "your-api-token"

headers = {
    "Authorization": f"SSWS {API_TOKEN}",
    "Content-Type": "application/json"
}

# Create User
def create_user(email, first_name, last_name):
    url = f"https://{OKTA_DOMAIN}/api/v1/users?activate=true"
    payload = {
        "profile": {
            "firstName": first_name,
            "lastName": last_name,
            "email": email,
            "login": email
        },
        "credentials": {
            "password": {"value": "TempP@ss123!"}
        }
    }
    response = requests.post(url, json=payload, headers=headers)
    return response.json()

# List Users
def list_users():
    url = f"https://{OKTA_DOMAIN}/api/v1/users"
    response = requests.get(url, headers=headers)
    return response.json()

# Assign User to Application
def assign_user_to_app(user_id, app_id):
    url = f"https://{OKTA_DOMAIN}/api/v1/apps/{app_id}/users"
    payload = {"id": user_id}
    response = requests.post(url, json=payload, headers=headers)
    return response.json()
```

---

# Privileged Access Management (PAM)

## Overview

PAM solutions secure, control, and monitor privileged access to critical assets.

## PAM Architecture

```
┌─────────────────────────────────────────────────────────────────────────────┐
│                     PRIVILEGED ACCESS MANAGEMENT                             │
└─────────────────────────────────────────────────────────────────────────────┘

                    ┌─────────────────────────┐
                    │      PAM SOLUTION       │
                    │                         │
                    │  • CyberArk             │
                    │  • BeyondTrust          │
                    │  • HashiCorp Vault      │
                    │  • Delinea              │
                    └────────────┬────────────┘
                                 │
           ┌─────────────────────┼─────────────────────┐
           │                     │                     │
           ▼                     ▼                     ▼
    ┌─────────────┐      ┌─────────────┐      ┌─────────────┐
    │  PASSWORD   │      │   SESSION   │      │   SECRETS   │
    │   VAULT     │      │  RECORDING  │      │ MANAGEMENT  │
    ├─────────────┤      ├─────────────┤      ├─────────────┤
    │ • Rotation  │      │ • SSH/RDP   │      │ • API Keys  │
    │ • Checkout  │      │ • Audit     │      │ • Certs     │
    │ • Discovery │      │ • Keystroke │      │ • Tokens    │
    └─────────────┘      └─────────────┘      └─────────────┘
           │                     │                     │
           └─────────────────────┼─────────────────────┘
                                 │
                                 ▼
              ┌───────────────────────────────────┐
              │         TARGET SYSTEMS            │
              │                                   │
              │  Servers │ Databases │ Cloud │ SaaS
              └───────────────────────────────────┘
```

## Key PAM Capabilities

| Capability | Description |
|------------|-------------|
| **Password Vaulting** | Secure storage of privileged credentials |
| **Just-In-Time Access** | Time-limited privilege elevation |
| **Session Management** | Record and monitor privileged sessions |
| **Credential Rotation** | Automatic password changes |
| **Discovery** | Find privileged accounts |
| **Least Privilege** | Enforce minimal access |

## Common PAM Solutions

| Solution | Type | Best For |
|----------|------|----------|
| CyberArk | Enterprise | Large enterprises, compliance |
| BeyondTrust | Enterprise | Windows-heavy environments |
| HashiCorp Vault | Open Source/Enterprise | DevOps, secrets management |
| Delinea (Thycotic) | Enterprise | Mid-market |
| AWS Secrets Manager | Cloud-native | AWS workloads |
| Azure Key Vault | Cloud-native | Azure workloads |

---

## HashiCorp Vault

### Overview

Vault is a secrets management tool that provides secure storage, dynamic secrets, encryption, and access control.

### Architecture

```
┌─────────────────────────────────────────────────────────────┐
│                    HASHICORP VAULT                          │
├─────────────────────────────────────────────────────────────┤
│                                                              │
│  ┌─────────────┐    ┌─────────────┐    ┌─────────────┐     │
│  │   SECRETS   │    │    AUTH     │    │   AUDIT     │     │
│  │   ENGINES   │    │   METHODS   │    │    LOGS     │     │
│  │             │    │             │    │             │     │
│  │ • KV        │    │ • Token     │    │ • File      │     │
│  │ • Database  │    │ • LDAP      │    │ • Syslog    │     │
│  │ • AWS       │    │ • OIDC      │    │ • Socket    │     │
│  │ • PKI       │    │ • AppRole   │    │             │     │
│  │ • Transit   │    │ • Kubernetes│    │             │     │
│  └─────────────┘    └─────────────┘    └─────────────┘     │
│                                                              │
└─────────────────────────────────────────────────────────────┘
```

### Docker Deployment

```yaml
# docker-compose.yml
version: '3.8'

services:
  vault:
    image: hashicorp/vault:latest
    container_name: vault
    ports:
      - "8200:8200"
    environment:
      VAULT_DEV_ROOT_TOKEN_ID: "dev-root-token"
      VAULT_DEV_LISTEN_ADDRESS: "0.0.0.0:8200"
    cap_add:
      - IPC_LOCK
    volumes:
      - vault_data:/vault/data
      - ./config:/vault/config

volumes:
  vault_data:
```

### Common Operations

```bash
# Initialize Vault
vault operator init

# Unseal Vault
vault operator unseal <key1>
vault operator unseal <key2>
vault operator unseal <key3>

# Login
vault login <root-token>

# Enable secrets engine
vault secrets enable -path=secret kv-v2

# Store secret
vault kv put secret/myapp/config \
  username="admin" \
  password="s3cr3t"

# Read secret
vault kv get secret/myapp/config

# Enable AWS secrets engine
vault secrets enable aws
vault write aws/config/root \
  access_key=AKIAEXAMPLE \
  secret_key=secretkey \
  region=us-east-1

# Generate dynamic AWS credentials
vault read aws/creds/my-role
```

### AppRole Authentication (for Applications)

```bash
# Enable AppRole
vault auth enable approle

# Create policy
vault policy write myapp-policy - <<EOF
path "secret/data/myapp/*" {
  capabilities = ["read"]
}
EOF

# Create AppRole
vault write auth/approle/role/myapp \
  token_policies="myapp-policy" \
  token_ttl=1h \
  token_max_ttl=4h

# Get Role ID and Secret ID
vault read auth/approle/role/myapp/role-id
vault write -f auth/approle/role/myapp/secret-id
```

### Python Integration

```python
import hvac

# Connect to Vault
client = hvac.Client(url='http://localhost:8200')
client.token = 'your-token'

# Check if authenticated
if client.is_authenticated():
    # Read secret
    secret = client.secrets.kv.v2.read_secret_version(
        path='myapp/config',
        mount_point='secret'
    )
    username = secret['data']['data']['username']
    password = secret['data']['data']['password']

    # Write secret
    client.secrets.kv.v2.create_or_update_secret(
        path='myapp/new-config',
        secret={'api_key': 'new-key-value'},
        mount_point='secret'
    )
```

---

*Identity Providers Guide - Multi-Cloud IAM Lab*
