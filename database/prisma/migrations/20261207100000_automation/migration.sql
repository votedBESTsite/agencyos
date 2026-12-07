CREATE TABLE "WorkflowTemplate" (
  "id" TEXT PRIMARY KEY, "name" TEXT NOT NULL UNIQUE, "description" TEXT NOT NULL, "category" TEXT NOT NULL,
  "definition" JSONB NOT NULL, "createdAt" TIMESTAMP(3) NOT NULL DEFAULT now()
);
CREATE TABLE "Workflow" (
  "id" TEXT PRIMARY KEY, "tenantId" TEXT NOT NULL REFERENCES "Tenant"("id") ON DELETE CASCADE,
  "ownerId" TEXT NOT NULL, "name" TEXT NOT NULL, "description" TEXT, "status" TEXT NOT NULL DEFAULT 'DRAFT' CHECK("status" IN ('DRAFT','ACTIVE','PAUSED','ARCHIVED')),
  "currentVersion" INTEGER NOT NULL DEFAULT 1, "definition" JSONB NOT NULL DEFAULT '{}', "deletedAt" TIMESTAMP(3),
  "createdAt" TIMESTAMP(3) NOT NULL DEFAULT now(), "updatedAt" TIMESTAMP(3) NOT NULL DEFAULT now(),
  UNIQUE("tenantId","id"), FOREIGN KEY("tenantId","ownerId") REFERENCES "User"("tenantId","id") ON DELETE RESTRICT
);
CREATE INDEX "Workflow_tenantId_status_idx" ON "Workflow"("tenantId","status");
CREATE TABLE "WorkflowVersion" (
  "id" TEXT PRIMARY KEY, "tenantId" TEXT NOT NULL, "workflowId" TEXT NOT NULL, "version" INTEGER NOT NULL,
  "definition" JSONB NOT NULL, "createdById" TEXT NOT NULL, "createdAt" TIMESTAMP(3) NOT NULL DEFAULT now(),
  UNIQUE("tenantId","workflowId","version"), FOREIGN KEY("tenantId","workflowId") REFERENCES "Workflow"("tenantId","id") ON DELETE CASCADE,
  FOREIGN KEY("tenantId","createdById") REFERENCES "User"("tenantId","id") ON DELETE RESTRICT
);
CREATE TABLE "WorkflowExecution" (
  "id" TEXT PRIMARY KEY, "tenantId" TEXT NOT NULL, "workflowId" TEXT NOT NULL, "versionId" TEXT,
  "trigger" TEXT NOT NULL, "status" TEXT NOT NULL DEFAULT 'QUEUED' CHECK("status" IN ('QUEUED','RUNNING','SUCCEEDED','FAILED','CANCELLED')),
  "input" JSONB NOT NULL DEFAULT '{}', "output" JSONB, "error" TEXT, "attempt" INTEGER NOT NULL DEFAULT 0,
  "maxAttempts" INTEGER NOT NULL DEFAULT 3, "startedAt" TIMESTAMP(3), "completedAt" TIMESTAMP(3), "createdAt" TIMESTAMP(3) NOT NULL DEFAULT now(),
  FOREIGN KEY("tenantId","workflowId") REFERENCES "Workflow"("tenantId","id") ON DELETE CASCADE,
  FOREIGN KEY("tenantId","workflowId","versionId") REFERENCES "WorkflowVersion"("tenantId","workflowId","id") ON DELETE SET NULL
);
CREATE INDEX "WorkflowExecution_tenantId_status_createdAt_idx" ON "WorkflowExecution"("tenantId","status","createdAt");
CREATE INDEX "WorkflowExecution_tenantId_workflowId_createdAt_idx" ON "WorkflowExecution"("tenantId","workflowId","createdAt");
CREATE TABLE "WorkflowTrigger" (
  "id" TEXT PRIMARY KEY,"tenantId" TEXT NOT NULL,"workflowId" TEXT NOT NULL,"kind" TEXT NOT NULL,"config" JSONB NOT NULL DEFAULT '{}',"enabled" BOOLEAN NOT NULL DEFAULT true,
  FOREIGN KEY("tenantId","workflowId") REFERENCES "Workflow"("tenantId","id") ON DELETE CASCADE
);
CREATE INDEX "WorkflowTrigger_tenantId_kind_enabled_idx" ON "WorkflowTrigger"("tenantId","kind","enabled");
CREATE TABLE "WorkflowCondition" (
  "id" TEXT PRIMARY KEY,"tenantId" TEXT NOT NULL,"workflowId" TEXT NOT NULL,"nodeId" TEXT NOT NULL,"definition" JSONB NOT NULL,
  FOREIGN KEY("tenantId","workflowId") REFERENCES "Workflow"("tenantId","id") ON DELETE CASCADE
);
CREATE TABLE "WorkflowAction" (
  "id" TEXT PRIMARY KEY,"tenantId" TEXT NOT NULL,"workflowId" TEXT NOT NULL,"nodeId" TEXT NOT NULL,"kind" TEXT NOT NULL,"config" JSONB NOT NULL DEFAULT '{}',"position" INTEGER NOT NULL DEFAULT 0,
  FOREIGN KEY("tenantId","workflowId") REFERENCES "Workflow"("tenantId","id") ON DELETE CASCADE
);
CREATE TABLE "WorkflowVariable" (
  "id" TEXT PRIMARY KEY,"tenantId" TEXT NOT NULL,"workflowId" TEXT NOT NULL,"name" TEXT NOT NULL,"scope" TEXT NOT NULL,"value" JSONB NOT NULL DEFAULT 'null',
  UNIQUE("tenantId","workflowId","name"), FOREIGN KEY("tenantId","workflowId") REFERENCES "Workflow"("tenantId","id") ON DELETE CASCADE
);
CREATE TABLE "WorkflowLog" (
  "id" TEXT PRIMARY KEY,"tenantId" TEXT NOT NULL,"executionId" TEXT NOT NULL,"level" TEXT NOT NULL,"message" TEXT NOT NULL,"metadata" JSONB NOT NULL DEFAULT '{}',"createdAt" TIMESTAMP(3) NOT NULL DEFAULT now(),
  FOREIGN KEY("tenantId","executionId") REFERENCES "WorkflowExecution"("tenantId","id") ON DELETE CASCADE
);
CREATE INDEX "WorkflowLog_tenantId_executionId_createdAt_idx" ON "WorkflowLog"("tenantId","executionId","createdAt");
CREATE TABLE "ScheduledJob" (
  "id" TEXT PRIMARY KEY,"tenantId" TEXT NOT NULL REFERENCES "Tenant"("id") ON DELETE CASCADE,"workflowId" TEXT NOT NULL,"kind" TEXT NOT NULL CHECK("kind" IN ('CRON','ONCE','DELAYED')),
  "schedule" TEXT NOT NULL,"runAt" TIMESTAMP(3),"nextRunAt" TIMESTAMP(3),"enabled" BOOLEAN NOT NULL DEFAULT true,"payload" JSONB NOT NULL DEFAULT '{}',"deletedAt" TIMESTAMP(3),"createdAt" TIMESTAMP(3) NOT NULL DEFAULT now(),
  FOREIGN KEY("tenantId","workflowId") REFERENCES "Workflow"("tenantId","id") ON DELETE CASCADE
);
CREATE INDEX "ScheduledJob_tenantId_enabled_nextRunAt_idx" ON "ScheduledJob"("tenantId","enabled","nextRunAt");
CREATE TABLE "Webhook" (
 "id" TEXT PRIMARY KEY,"tenantId" TEXT NOT NULL REFERENCES "Tenant"("id") ON DELETE CASCADE,"workflowId" TEXT,"name" TEXT NOT NULL,"secretHash" TEXT NOT NULL,
 "direction" TEXT NOT NULL CHECK("direction" IN ('INCOMING','OUTGOING')),"url" TEXT,"enabled" BOOLEAN NOT NULL DEFAULT true,"lastCalledAt" TIMESTAMP(3),"deletedAt" TIMESTAMP(3),"createdAt" TIMESTAMP(3) NOT NULL DEFAULT now(),
 FOREIGN KEY("tenantId","workflowId") REFERENCES "Workflow"("tenantId","id") ON DELETE CASCADE
);
CREATE INDEX "Webhook_tenantId_direction_enabled_idx" ON "Webhook"("tenantId","direction","enabled");
CREATE TABLE "EventSubscription" (
 "id" TEXT PRIMARY KEY,"tenantId" TEXT NOT NULL REFERENCES "Tenant"("id") ON DELETE CASCADE,"workflowId" TEXT NOT NULL,"eventType" TEXT NOT NULL,"enabled" BOOLEAN NOT NULL DEFAULT true,
 UNIQUE("tenantId","workflowId","eventType"), FOREIGN KEY("tenantId","workflowId") REFERENCES "Workflow"("tenantId","id") ON DELETE CASCADE
);
CREATE INDEX "EventSubscription_tenantId_eventType_enabled_idx" ON "EventSubscription"("tenantId","eventType","enabled");
CREATE TABLE "ApprovalFlow" (
 "id" TEXT PRIMARY KEY,"tenantId" TEXT NOT NULL REFERENCES "Tenant"("id") ON DELETE CASCADE,"workflowId" TEXT NOT NULL,"executionId" TEXT NOT NULL,"approvers" JSONB NOT NULL,
 "mode" TEXT NOT NULL CHECK("mode" IN ('SINGLE','SEQUENTIAL','PARALLEL')),"status" TEXT NOT NULL DEFAULT 'PENDING' CHECK("status" IN ('PENDING','APPROVED','REJECTED','EXPIRED')),
 "expiresAt" TIMESTAMP(3),"completedAt" TIMESTAMP(3),"createdAt" TIMESTAMP(3) NOT NULL DEFAULT now(),
 FOREIGN KEY("tenantId","workflowId") REFERENCES "Workflow"("tenantId","id") ON DELETE CASCADE,
 FOREIGN KEY("tenantId","executionId") REFERENCES "WorkflowExecution"("tenantId","id") ON DELETE CASCADE
);
CREATE INDEX "ApprovalFlow_tenantId_status_expiresAt_idx" ON "ApprovalFlow"("tenantId","status","expiresAt");
CREATE TABLE "AutomationMetric" (
 "id" TEXT PRIMARY KEY,"tenantId" TEXT NOT NULL REFERENCES "Tenant"("id") ON DELETE CASCADE,"workflowId" TEXT,"key" TEXT NOT NULL,"value" DOUBLE PRECISION NOT NULL,"periodStart" TIMESTAMP(3) NOT NULL,"periodEnd" TIMESTAMP(3) NOT NULL,"createdAt" TIMESTAMP(3) NOT NULL DEFAULT now(),
 FOREIGN KEY("tenantId","workflowId") REFERENCES "Workflow"("tenantId","id") ON DELETE CASCADE
);
CREATE INDEX "AutomationMetric_tenantId_key_periodStart_idx" ON "AutomationMetric"("tenantId","key","periodStart");
INSERT INTO "WorkflowTemplate"("id","name","description","category","definition") VALUES
('tpl-lead-follow-up','Lead Follow-Up','Create follow-up task when a lead is added','CRM','{"trigger":{"kind":"lead.created"},"conditions":[],"actions":[{"kind":"create_task","config":{"title":"Follow up with new lead"}}]}'),
('tpl-invoice-reminder','Invoice Reminder','Schedule reminder for unpaid invoices','Billing','{"trigger":{"kind":"invoice.sent"},"conditions":[],"actions":[{"kind":"send_notification","config":{"message":"Invoice reminder"}}]}'),
('tpl-support-escalation','Support Escalation','Escalate urgent or aging support tickets','Support','{"trigger":{"kind":"ticket.created"},"conditions":[],"actions":[{"kind":"create_task","config":{"title":"Review support escalation"}}]}'),
('tpl-client-onboarding','Client Onboarding','Create onboarding project for new clients','Projects','{"trigger":{"kind":"company.created"},"conditions":[],"actions":[{"kind":"create_project","config":{"name":"Client onboarding"}}]}') ON CONFLICT DO NOTHING;
INSERT INTO "Permission"("id","key","description") VALUES ('perm_workflow_create','workflow:create','Create workflows'),('perm_workflow_update','workflow:update','Update workflows'),('perm_workflow_delete','workflow:delete','Delete workflows'),('perm_workflow_execute','workflow:execute','Execute workflows'),('perm_workflow_admin','workflow:admin','Administer automation'),('perm_workflow_template','workflow:template','Manage workflow templates'),('perm_webhook_create','webhook:create','Create webhooks'),('perm_webhook_manage','webhook:manage','Manage webhooks'),('perm_approval_create','approval:create','Create approvals'),('perm_approval_manage','approval:manage','Manage approvals') ON CONFLICT("key") DO NOTHING;
INSERT INTO "RolePermission"("roleId","permissionId") SELECT r."id",p."id" FROM "Role" r CROSS JOIN "Permission" p WHERE r."name"='Super Admin' AND p."key" LIKE 'workflow:%' OR r."name"='Super Admin' AND p."key" LIKE 'webhook:%' OR r."name"='Super Admin' AND p."key" LIKE 'approval:%' ON CONFLICT DO NOTHING;
