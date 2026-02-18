# Legacy IAM Migration Guide

## Migrating from Legacy Systems to Modern Identity Platforms

---

## Overview

This guide documents strategies for migrating from legacy IAM systems (on-premises AD, LDAP, custom systems) to modern cloud-native identity platforms like Okta, OGA (Open Policy Agent for authorization), and cloud IAM.

---

## Migration Architecture

```
┌─────────────────────────────────────────────────────────────────────────────┐
│                    LEGACY TO MODERN IAM MIGRATION                            │
└─────────────────────────────────────────────────────────────────────────────┘

  LEGACY STATE                    TRANSITION                    TARGET STATE
┌─────────────────┐           ┌─────────────────┐           ┌─────────────────┐
│                 │           │                 │           │                 │
│ • On-Prem AD    │           │ • Hybrid Mode   │           │ • Okta/Azure AD │
│ • Legacy LDAP   │    ───►   │ • Sync/Bridge   │    ───►   │ • Cloud-Native  │
│ • Custom Auth   │           │ • Gradual Move  │           │ • Zero Trust    │
│ • Local PAM     │           │ • Parallel Run  │           │ • Modern PAM    │
│                 │           │                 │           │                 │
└─────────────────┘           └─────────────────┘           └─────────────────┘

Timeline: Phase 1 (3mo) → Phase 2 (3mo) → Phase 3 (3mo) → Decommission
```

---

## Common Migration Scenarios

### Scenario 1: On-Premises AD → Okta + Cloud

```
BEFORE:
┌─────────────────────────────────────┐
│          ON-PREMISES                │
│                                     │
│  ┌─────────────┐    ┌───────────┐  │
│  │   Active    │    │  Legacy   │  │
│  │  Directory  │───►│   Apps    │  │
│  └─────────────┘    └───────────┘  │
│         │                          │
│         ▼                          │
│  ┌─────────────┐                   │
│  │   Users     │                   │
│  └─────────────┘                   │
└─────────────────────────────────────┘

AFTER:
┌───────────────────────────────────────────────────────────┐
│                                                            │
│         ┌─────────────────┐                               │
│         │      OKTA       │                               │
│         │  (Primary IdP)  │                               │
│         └────────┬────────┘                               │
│                  │                                        │
│    ┌─────────────┼─────────────┬───────────────┐         │
│    │             │             │               │         │
│    ▼             ▼             ▼               ▼         │
│ ┌──────┐    ┌──────┐    ┌──────────┐    ┌──────────┐   │
│ │ AWS  │    │Azure │    │  Cloud   │    │  Legacy  │   │
│ │      │    │      │    │   Apps   │    │  (Agent) │   │
│ └──────┘    └──────┘    └──────────┘    └──────────┘   │
│                                                          │
│  ┌─────────────┐                                        │
│  │  AD (Sync)  │ ◄── Okta AD Agent (read-only)         │
│  └─────────────┘                                        │
└───────────────────────────────────────────────────────────┘
```

### Scenario 2: Custom LDAP → Azure AD + OPA

```
BEFORE:                              AFTER:
┌──────────────────┐                ┌──────────────────────────────┐
│  Custom LDAP     │                │        AZURE AD              │
│  ┌────────────┐  │                │   (Identity Provider)        │
│  │ Users      │  │                └──────────────┬───────────────┘
│  │ Groups     │  │                               │
│  │ ACLs       │  │                               ▼
│  └────────────┘  │                ┌──────────────────────────────┐
│        │         │                │           OPA                │
│        ▼         │                │  (Open Policy Agent)         │
│  ┌────────────┐  │                │                              │
│  │ Applications│ │                │  Fine-grained Authorization  │
│  └────────────┘  │                └──────────────┬───────────────┘
└──────────────────┘                               │
                                                   ▼
                                    ┌──────────────────────────────┐
                                    │       APPLICATIONS           │
                                    └──────────────────────────────┘
```

---

## Migration Phases

### Phase 1: Assessment & Planning

```
┌─────────────────────────────────────────────────────────────────┐
│                    PHASE 1: DISCOVERY                            │
├─────────────────────────────────────────────────────────────────┤
│                                                                  │
│  1. INVENTORY                                                    │
│     □ Count users (active, inactive, service accounts)          │
│     □ List groups and memberships                               │
│     □ Document applications using legacy IdP                    │
│     □ Map authentication flows                                  │
│                                                                  │
│  2. DEPENDENCIES                                                 │
│     □ LDAP queries in applications                              │
│     □ Kerberos/NTLM authentication                              │
│     □ Custom integrations                                       │
│     □ Service accounts and automation                           │
│                                                                  │
│  3. REQUIREMENTS                                                 │
│     □ MFA requirements                                          │
│     □ Compliance (SOC2, HIPAA, etc.)                           │
│     □ Audit logging needs                                       │
│     □ SLAs and uptime requirements                              │
│                                                                  │
└─────────────────────────────────────────────────────────────────┘
```

### Phase 2: Parallel Deployment

```yaml
# Okta AD Agent Configuration
agent:
  name: "okta-ad-agent"
  mode: "read-only"  # Start read-only
  sync_interval: 60  # minutes

  directories:
    - name: "Corporate AD"
      type: "active_directory"
      hosts:
        - "dc1.corp.local"
        - "dc2.corp.local"
      base_dn: "DC=corp,DC=local"
      bind_user: "svc_okta@corp.local"

  sync_options:
    users: true
    groups: true
    passwords: false  # Phase 2: enable password sync

  attribute_mapping:
    okta_login: "userPrincipalName"
    okta_email: "mail"
    okta_first_name: "givenName"
    okta_last_name: "sn"
    okta_department: "department"
```

### Phase 3: Application Migration

```
Application Migration Order:
┌────────────────────────────────────────────────────────┐
│                                                         │
│  WAVE 1: Low Risk                                      │
│  ├── Developer tools                                   │
│  ├── Non-critical SaaS                                 │
│  └── Internal documentation                            │
│                                                         │
│  WAVE 2: Medium Risk                                   │
│  ├── HR systems                                        │
│  ├── Collaboration tools                               │
│  └── Project management                                │
│                                                         │
│  WAVE 3: High Risk                                     │
│  ├── Financial systems                                 │
│  ├── Production applications                           │
│  └── Customer-facing systems                           │
│                                                         │
│  WAVE 4: Critical                                      │
│  ├── Core infrastructure                               │
│  ├── Security systems                                  │
│  └── Legacy systems requiring custom work              │
│                                                         │
└────────────────────────────────────────────────────────┘
```

---

## Open Policy Agent (OPA) for Authorization

### Overview

OPA provides fine-grained authorization that can replace legacy ACL systems.

```
┌─────────────────────────────────────────────────────────────────┐
│                    OPA AUTHORIZATION FLOW                        │
└─────────────────────────────────────────────────────────────────┘

  ┌─────────┐     ┌─────────┐     ┌─────────┐     ┌─────────┐
  │  User   │────►│  App    │────►│   OPA   │────►│ Resource│
  └─────────┘     └─────────┘     └─────────┘     └─────────┘
       │               │               │
       │               │               │
       │               │     ┌─────────┴─────────┐
       │               │     │                   │
       │               │     ▼                   ▼
       │               │  ┌──────────┐    ┌───────────┐
       │               │  │  Policy  │    │   Data    │
       │               │  │  (Rego)  │    │  (JSON)   │
       │               │  └──────────┘    └───────────┘
       │               │
       │  ┌────────────┴────────────┐
       │  │     Authorization       │
       │  │        Decision         │
       │  │    (Allow/Deny)         │
       │  └─────────────────────────┘
       │
       └── JWT Token with claims
```

### OPA Policy Example (Rego)

```rego
# policy.rego
package authz

default allow = false

# Allow if user has admin role
allow {
    input.user.roles[_] == "admin"
}

# Allow if user owns the resource
allow {
    input.user.id == input.resource.owner
}

# Allow read access to public resources
allow {
    input.action == "read"
    input.resource.public == true
}

# Role-based access to specific resources
allow {
    input.action == "read"
    input.resource.type == "document"
    input.user.department == input.resource.department
}

# Time-based access (business hours only)
allow {
    input.action == "write"
    time.clock(time.now_ns())[0] >= 9  # After 9 AM
    time.clock(time.now_ns())[0] < 17  # Before 5 PM
}
```

### OPA Integration with Applications

```python
# Python OPA integration
import requests

OPA_URL = "http://localhost:8181/v1/data/authz/allow"

def check_authorization(user, action, resource):
    """
    Check if user is authorized to perform action on resource
    """
    input_data = {
        "input": {
            "user": {
                "id": user.id,
                "roles": user.roles,
                "department": user.department
            },
            "action": action,
            "resource": {
                "type": resource.type,
                "id": resource.id,
                "owner": resource.owner,
                "department": resource.department,
                "public": resource.public
            }
        }
    }

    response = requests.post(OPA_URL, json=input_data)
    result = response.json()

    return result.get("result", False)

# Usage
if check_authorization(current_user, "read", document):
    return document.content
else:
    raise PermissionDenied("Access denied")
```

### OPA Deployment

```yaml
# docker-compose.yml
version: '3.8'

services:
  opa:
    image: openpolicyagent/opa:latest
    ports:
      - "8181:8181"
    command:
      - "run"
      - "--server"
      - "--log-level=info"
      - "/policies"
    volumes:
      - ./policies:/policies

  # Bundle server for policy distribution
  bundle-server:
    image: nginx:alpine
    ports:
      - "8080:80"
    volumes:
      - ./bundles:/usr/share/nginx/html
```

---

## Migration Checklist

### Pre-Migration
- [ ] Complete user inventory
- [ ] Document all applications and auth methods
- [ ] Identify service accounts
- [ ] Map group memberships
- [ ] Document custom integrations
- [ ] Plan rollback procedures

### During Migration
- [ ] Deploy identity sync agents
- [ ] Enable SSO for pilot applications
- [ ] Configure MFA policies
- [ ] Migrate groups in phases
- [ ] Update service accounts
- [ ] Monitor authentication failures

### Post-Migration
- [ ] Verify all users can authenticate
- [ ] Confirm application access
- [ ] Review audit logs
- [ ] Update documentation
- [ ] Train support staff
- [ ] Plan legacy decommission

---

## Rollback Procedures

```bash
# Emergency rollback script
#!/bin/bash

echo "=== IAM Migration Rollback ==="

# 1. Disable new IdP SSO
curl -X POST "https://okta.example.com/api/v1/apps/${APP_ID}/lifecycle/deactivate" \
  -H "Authorization: SSWS ${OKTA_TOKEN}"

# 2. Re-enable legacy authentication
# (Application-specific commands)

# 3. Update DNS/load balancer
# Point auth endpoints back to legacy

# 4. Notify users
echo "Sending rollback notification..."

# 5. Document incident
echo "$(date): Rollback initiated - Reason: $1" >> /var/log/iam-migration.log
```

---

## Success Metrics

| Metric | Target | Measurement |
|--------|--------|-------------|
| User adoption | 95% within 30 days | Login analytics |
| SSO success rate | 99.9% | Auth logs |
| MFA enrollment | 100% | Okta reports |
| Support tickets | < 5% increase | Helpdesk data |
| Auth latency | < 200ms | APM tools |

---

*Legacy IAM Migration Guide - Multi-Cloud IAM Lab*
