# Azure Entra ID (Azure AD) Security Guide

## Identity and Access Management on Microsoft Azure

---

## Overview

Microsoft Entra ID (formerly Azure Active Directory) is Microsoft's cloud-based identity and access management service. It provides authentication, authorization, and identity governance for Azure resources and thousands of SaaS applications.

---

## Entra ID Architecture

```
┌─────────────────────────────────────────────────────────────────┐
│                     MICROSOFT ENTRA ID                          │
├─────────────────────────────────────────────────────────────────┤
│                                                                  │
│  ┌─────────────┐    ┌─────────────┐    ┌─────────────┐         │
│  │    USERS    │    │   GROUPS    │    │    APPS     │         │
│  │             │    │             │    │             │         │
│  │ • Members   │    │ • Security  │    │ • Enterprise│         │
│  │ • Guests    │    │ • M365      │    │ • App Regs  │         │
│  │ • Service   │    │ • Dynamic   │    │ • Service   │         │
│  │   Principals│    │             │    │   Principals│         │
│  └──────┬──────┘    └──────┬──────┘    └──────┬──────┘         │
│         │                  │                  │                 │
│         └──────────────────┼──────────────────┘                 │
│                            │                                    │
│                            ▼                                    │
│         ┌─────────────────────────────────────┐                │
│         │           AZURE RBAC                 │                │
│         │                                      │                │
│         │  ┌──────────┐  ┌──────────────────┐ │                │
│         │  │  ROLES   │  │     SCOPES       │ │                │
│         │  │          │  │                  │ │                │
│         │  │• Owner   │  │• Management Group│ │                │
│         │  │• Contrib │  │• Subscription    │ │                │
│         │  │• Reader  │  │• Resource Group  │ │                │
│         │  │• Custom  │  │• Resource        │ │                │
│         │  └──────────┘  └──────────────────┘ │                │
│         └─────────────────────────────────────┘                │
│                            │                                    │
│                            ▼                                    │
│                   ┌─────────────────┐                          │
│                   │ AZURE RESOURCES │                          │
│                   │                 │                          │
│                   │ • VMs           │                          │
│                   │ • Storage       │                          │
│                   │ • Databases     │                          │
│                   │ • App Services  │                          │
│                   └─────────────────┘                          │
│                                                                  │
└─────────────────────────────────────────────────────────────────┘
```

---

## Core Concepts

### 1. Users

| Type | Description |
|------|-------------|
| **Member** | Internal users in your organization |
| **Guest** | External users (B2B collaboration) |
| **Service Principal** | Application identities |

### 2. Groups

| Type | Description |
|------|-------------|
| **Security** | Used for access control |
| **Microsoft 365** | Collaboration (Teams, SharePoint) |
| **Dynamic** | Membership based on user attributes |
| **Assigned** | Manual membership |

### 3. Administrative Units

Logical containers for delegated administration:
```
Tenant
├── AU: North America
│   ├── Users (NA region)
│   └── Groups (NA region)
└── AU: Europe
    ├── Users (EU region)
    └── Groups (EU region)
```

---

## Azure RBAC

### Role Assignment Components

```
┌─────────────────────────────────────────────────────┐
│               ROLE ASSIGNMENT                        │
├─────────────────────────────────────────────────────┤
│                                                      │
│   WHO (Security Principal)                          │
│   ├── User                                          │
│   ├── Group                                         │
│   ├── Service Principal                             │
│   └── Managed Identity                              │
│                                                      │
│   WHAT (Role Definition)                            │
│   ├── Owner (full access + delegate)               │
│   ├── Contributor (full access, no delegate)       │
│   ├── Reader (read-only)                           │
│   └── Custom roles                                  │
│                                                      │
│   WHERE (Scope)                                     │
│   ├── Management Group                              │
│   ├── Subscription                                  │
│   ├── Resource Group                                │
│   └── Resource                                      │
│                                                      │
└─────────────────────────────────────────────────────┘
```

### Built-in Roles

| Role | Description |
|------|-------------|
| Owner | Full access including RBAC |
| Contributor | Full access except RBAC |
| Reader | Read-only access |
| User Access Administrator | Manage user access |
| Security Admin | Security Center access |
| Security Reader | Security read access |

### Custom Role Example

```json
{
  "Name": "VM Operator",
  "Description": "Can start and stop VMs",
  "Actions": [
    "Microsoft.Compute/virtualMachines/start/action",
    "Microsoft.Compute/virtualMachines/restart/action",
    "Microsoft.Compute/virtualMachines/deallocate/action",
    "Microsoft.Compute/virtualMachines/read"
  ],
  "NotActions": [],
  "DataActions": [],
  "NotDataActions": [],
  "AssignableScopes": [
    "/subscriptions/{subscription-id}"
  ]
}
```

---

## Conditional Access

### Policy Structure

```
┌─────────────────────────────────────────────────────┐
│            CONDITIONAL ACCESS POLICY                 │
├─────────────────────────────────────────────────────┤
│                                                      │
│  ASSIGNMENTS (IF)                                   │
│  ├── Users and Groups                               │
│  │   ├── Include: All users                        │
│  │   └── Exclude: Break-glass accounts             │
│  ├── Cloud Apps                                     │
│  │   └── All cloud apps                            │
│  └── Conditions                                     │
│      ├── Sign-in risk: Medium, High                │
│      ├── Device platforms: Any                     │
│      ├── Locations: Exclude trusted                │
│      └── Client apps: Browser, Mobile              │
│                                                      │
│  ACCESS CONTROLS (THEN)                             │
│  ├── Grant                                          │
│  │   ├── Require MFA                               │
│  │   ├── Require compliant device                  │
│  │   └── Require hybrid Azure AD join              │
│  └── Session                                        │
│      ├── Sign-in frequency: 8 hours                │
│      └── Persistent browser: Never                 │
│                                                      │
└─────────────────────────────────────────────────────┘
```

### Common Policies

#### Require MFA for All Users
```json
{
  "displayName": "Require MFA for All Users",
  "state": "enabled",
  "conditions": {
    "users": {
      "includeUsers": ["All"],
      "excludeUsers": ["break-glass-account-id"]
    },
    "applications": {
      "includeApplications": ["All"]
    }
  },
  "grantControls": {
    "operator": "OR",
    "builtInControls": ["mfa"]
  }
}
```

#### Block Legacy Authentication
```json
{
  "displayName": "Block Legacy Auth",
  "state": "enabled",
  "conditions": {
    "users": {
      "includeUsers": ["All"]
    },
    "applications": {
      "includeApplications": ["All"]
    },
    "clientAppTypes": [
      "exchangeActiveSync",
      "other"
    ]
  },
  "grantControls": {
    "operator": "OR",
    "builtInControls": ["block"]
  }
}
```

---

## Privileged Identity Management (PIM)

### Just-In-Time Access

```
Normal State:
  User ──── Reader Role ──── Resources

Elevated State (time-limited):
  User ──── Owner Role ──── Resources
        └── (4 hour activation)
```

### PIM Configuration

```powershell
# Activate eligible role
Connect-MgGraph -Scopes "RoleManagement.ReadWrite.Directory"

$params = @{
    PrincipalId = "user-object-id"
    RoleDefinitionId = "role-definition-id"
    DirectoryScopeId = "/"
    Action = "selfActivate"
    Justification = "Need to modify security settings"
    ScheduleInfo = @{
        StartDateTime = (Get-Date)
        Expiration = @{
            Type = "AfterDuration"
            Duration = "PT4H"  # 4 hours
        }
    }
}

New-MgRoleManagementDirectoryRoleAssignmentScheduleRequest -BodyParameter $params
```

---

## Service Principals & Managed Identities

### App Registration vs Service Principal

| Component | Purpose |
|-----------|---------|
| **App Registration** | Application definition (template) |
| **Service Principal** | Instance in tenant (runtime identity) |
| **Managed Identity** | Azure-managed SP (no credential management) |

### Create Service Principal

```bash
# Azure CLI
az ad sp create-for-rbac \
  --name "MyApp-ServicePrincipal" \
  --role Contributor \
  --scopes /subscriptions/{subscription-id}
```

### Managed Identity Types

| Type | Description |
|------|-------------|
| **System-assigned** | Tied to resource lifecycle |
| **User-assigned** | Independent, reusable |

```bash
# Enable system-assigned identity on VM
az vm identity assign \
  --resource-group myRG \
  --name myVM
```

---

## CLI Quick Reference

### Azure CLI

```bash
# Users
az ad user create --display-name "John Doe" --user-principal-name john@domain.com --password "TempP@ss123!"
az ad user list --query "[].{Name:displayName, UPN:userPrincipalName}"
az ad user delete --id john@domain.com

# Groups
az ad group create --display-name "Developers" --mail-nickname "developers"
az ad group member add --group "Developers" --member-id {user-object-id}
az ad group list

# Role Assignments
az role assignment create --assignee john@domain.com --role "Contributor" --scope /subscriptions/{sub-id}
az role assignment list --assignee john@domain.com
az role assignment delete --assignee john@domain.com --role "Contributor"

# Service Principals
az ad sp list --display-name "MyApp"
az ad sp credential reset --id {app-id}
```

### PowerShell (Microsoft Graph)

```powershell
# Connect
Connect-MgGraph -Scopes "User.ReadWrite.All", "Directory.ReadWrite.All"

# Users
Get-MgUser -UserId "john@domain.com"
New-MgUser -DisplayName "John Doe" -UserPrincipalName "john@domain.com" -PasswordProfile @{Password="TempP@ss123!"}

# Groups
Get-MgGroup -Filter "displayName eq 'Developers'"
New-MgGroupMember -GroupId {group-id} -DirectoryObjectId {user-id}

# Roles
Get-MgRoleManagementDirectoryRoleDefinition
Get-MgRoleManagementDirectoryRoleAssignment -Filter "principalId eq '{user-id}'"
```

---

## Security Best Practices

1. **Enable Security Defaults** or use Conditional Access
2. **Implement PIM** for privileged roles
3. **Use Managed Identities** instead of service principal secrets
4. **Block legacy authentication**
5. **Enable Identity Protection** risk policies
6. **Regular access reviews**
7. **Monitor sign-in logs**

---

*Azure Entra ID Documentation - Multi-Cloud IAM Lab*
