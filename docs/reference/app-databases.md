---
title: Keeping database setup with the app
description: App-owned declarations with CloudNativePG doing the provisioning.
---

CloudNativePG already handles roles and `Database` resources. The annoying part
is having to remember which central file to edit when an app is added.

The repository's database generator reads `database.yaml` beside each app and
produces the shared cluster's role patch and `Database` resources. Run
`just databases`, then `just validate`. CI checks that the generated files match
the app declarations. Credentials still come from the existing secret resources;
the generator doesn't read or create passwords.

```yaml
role:
  name: example
  login: true
  passwordSecret:
    name: example-db-secret
databases:
  - metadataName: example
    name: example
credentials:
  item: example
  usernameProperty: username
  passwordProperty: password
```

An app can own multiple databases, such as a main database and a log database.
The generated resources keep `databaseReclaimPolicy: retain`, so removing a
declaration doesn't ask CloudNativePG to drop its PostgreSQL database. Removing a
role from the managed list also isn't a request to drop the role. Retained data
needs a separate, deliberate cleanup decision.

The role password secret must exist in the PostgreSQL cluster's namespace, with
the expected `username` and `password` keys. The application needs its own secret
in its own namespace. An ExternalSecret in the application namespace can't be
referenced across namespaces by the PostgreSQL cluster. Keep that credential
delivery declared too; this workflow doesn't make it optional.

For a new app, the optional `credentials` block generates that cluster-side
ExternalSecret from a 1Password item. The application-side ExternalSecret still
lives with the app. Existing declarations keep using their existing secrets;
adding credential ownership to an existing secret needs a separate migration.

For an existing database, preserve the resource name, database name, owner,
cluster, and namespace during the move. Render the old and new manifests and
compare their identities and specs before deploying. CloudNativePG doesn't
support renaming a database by editing `spec.name`.

Atlas can be useful for schemas we own. For third-party apps, let their supported
migration process manage tables. A role and an empty database are infrastructure;
an app's internal schema belongs to the app.

References: [database management](https://cloudnative-pg.io/docs/current/declarative_database_management/)
and [role management](https://cloudnative-pg.io/documentation/current/declarative_role_management/).
