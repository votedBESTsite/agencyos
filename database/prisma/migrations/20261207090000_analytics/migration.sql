CREATE TABLE "EventType" (
  "id" TEXT PRIMARY KEY, "key" TEXT NOT NULL UNIQUE, "description" TEXT, "createdAt" TIMESTAMP(3) NOT NULL DEFAULT now()
);
CREATE TABLE "Event" (
  "id" TEXT PRIMARY KEY, "tenantId" TEXT NOT NULL REFERENCES "Tenant"("id") ON DELETE CASCADE,
  "eventTypeId" TEXT NOT NULL REFERENCES "EventType"("id") ON DELETE RESTRICT,
  "eventType" TEXT NOT NULL, "entityType" TEXT, "entityId" TEXT, "userId" TEXT,
  "metadata" JSONB NOT NULL DEFAULT '{}', "occurredAt" TIMESTAMP(3) NOT NULL DEFAULT now(), "deletedAt" TIMESTAMP(3),
  FOREIGN KEY("tenantId","userId") REFERENCES "User"("tenantId","id") ON DELETE SET NULL
);
CREATE INDEX "Event_tenantId_eventType_occurredAt_idx" ON "Event"("tenantId","eventType","occurredAt");
CREATE INDEX "Event_tenantId_entityType_entityId_idx" ON "Event"("tenantId","entityType","entityId");
CREATE INDEX "Event_tenantId_userId_occurredAt_idx" ON "Event"("tenantId","userId","occurredAt");
CREATE TABLE "Dashboard" (
 "id" TEXT PRIMARY KEY,"tenantId" TEXT NOT NULL REFERENCES "Tenant"("id") ON DELETE CASCADE,"ownerId" TEXT,"name" TEXT NOT NULL,"visibility" TEXT NOT NULL DEFAULT 'PERSONAL' CHECK("visibility" IN ('PERSONAL','TEAM','COMPANY')),"layout" JSONB NOT NULL DEFAULT '[]',"isDefault" BOOLEAN NOT NULL DEFAULT false,"deletedAt" TIMESTAMP(3),"createdAt" TIMESTAMP(3) NOT NULL DEFAULT now(),"updatedAt" TIMESTAMP(3) NOT NULL DEFAULT now(),
 FOREIGN KEY("tenantId","ownerId") REFERENCES "User"("tenantId","id") ON DELETE SET NULL
);
CREATE INDEX "Dashboard_tenantId_ownerId_visibility_idx" ON "Dashboard"("tenantId","ownerId","visibility");
CREATE TABLE "DashboardWidget" (
 "id" TEXT PRIMARY KEY,"tenantId" TEXT NOT NULL,"dashboardId" TEXT NOT NULL,"kind" TEXT NOT NULL,"title" TEXT NOT NULL,"config" JSONB NOT NULL DEFAULT '{}',"position" JSONB NOT NULL DEFAULT '{}',"deletedAt" TIMESTAMP(3),"createdAt" TIMESTAMP(3) NOT NULL DEFAULT now(),"updatedAt" TIMESTAMP(3) NOT NULL DEFAULT now(),
 FOREIGN KEY("tenantId","dashboardId") REFERENCES "Dashboard"("tenantId","id") ON DELETE CASCADE
);
CREATE INDEX "DashboardWidget_tenantId_dashboardId_idx" ON "DashboardWidget"("tenantId","dashboardId");
CREATE TABLE "ReportTemplate" (
 "id" TEXT PRIMARY KEY,"name" TEXT NOT NULL,"kind" TEXT NOT NULL,"definition" JSONB NOT NULL,"createdAt" TIMESTAMP(3) NOT NULL DEFAULT now(),UNIQUE("name")
);
CREATE TABLE "Report" (
 "id" TEXT PRIMARY KEY,"tenantId" TEXT NOT NULL REFERENCES "Tenant"("id") ON DELETE CASCADE,"ownerId" TEXT,"templateId" TEXT REFERENCES "ReportTemplate"("id") ON DELETE SET NULL,"name" TEXT NOT NULL,"kind" TEXT NOT NULL,"definition" JSONB NOT NULL DEFAULT '{}',"deletedAt" TIMESTAMP(3),"createdAt" TIMESTAMP(3) NOT NULL DEFAULT now(),"updatedAt" TIMESTAMP(3) NOT NULL DEFAULT now(),
 FOREIGN KEY("tenantId","ownerId") REFERENCES "User"("tenantId","id") ON DELETE SET NULL
);
CREATE INDEX "Report_tenantId_ownerId_kind_idx" ON "Report"("tenantId","ownerId","kind");
CREATE TABLE "ScheduledReport" (
 "id" TEXT PRIMARY KEY,"tenantId" TEXT NOT NULL REFERENCES "Tenant"("id") ON DELETE CASCADE,"reportId" TEXT NOT NULL,"schedule" TEXT NOT NULL,"format" TEXT NOT NULL DEFAULT 'CSV',"recipients" JSONB NOT NULL DEFAULT '[]',"nextRunAt" TIMESTAMP(3),"lastRunAt" TIMESTAMP(3),"enabled" BOOLEAN NOT NULL DEFAULT true,"deletedAt" TIMESTAMP(3),"createdAt" TIMESTAMP(3) NOT NULL DEFAULT now(),"updatedAt" TIMESTAMP(3) NOT NULL DEFAULT now(),
 FOREIGN KEY("tenantId","reportId") REFERENCES "Report"("tenantId","id") ON DELETE CASCADE
);
CREATE INDEX "ScheduledReport_tenantId_enabled_nextRunAt_idx" ON "ScheduledReport"("tenantId","enabled","nextRunAt");
CREATE TABLE "KpiDefinition" (
 "id" TEXT PRIMARY KEY,"tenantId" TEXT NOT NULL REFERENCES "Tenant"("id") ON DELETE CASCADE,"key" TEXT NOT NULL,"name" TEXT NOT NULL,"unit" TEXT NOT NULL DEFAULT 'number',"definition" JSONB NOT NULL DEFAULT '{}',"deletedAt" TIMESTAMP(3),"createdAt" TIMESTAMP(3) NOT NULL DEFAULT now(),UNIQUE("tenantId","key")
);
CREATE TABLE "KpiValue" (
 "id" TEXT PRIMARY KEY,"tenantId" TEXT NOT NULL,"definitionId" TEXT NOT NULL,"value" DECIMAL(20,6) NOT NULL,"periodStart" TIMESTAMP(3) NOT NULL,"periodEnd" TIMESTAMP(3) NOT NULL,"dimensions" JSONB NOT NULL DEFAULT '{}',"createdAt" TIMESTAMP(3) NOT NULL DEFAULT now(),
 FOREIGN KEY("tenantId","definitionId") REFERENCES "KpiDefinition"("tenantId","id") ON DELETE CASCADE,UNIQUE("tenantId","definitionId","periodStart","periodEnd")
);
CREATE INDEX "KpiValue_tenantId_periodStart_idx" ON "KpiValue"("tenantId","periodStart");
CREATE TABLE "Forecast" (
 "id" TEXT PRIMARY KEY,"tenantId" TEXT NOT NULL REFERENCES "Tenant"("id") ON DELETE CASCADE,"ownerId" TEXT,"name" TEXT NOT NULL,"metric" TEXT NOT NULL,"method" TEXT NOT NULL CHECK("method" IN ('LINEAR','MOVING_AVERAGE','WEIGHTED_PIPELINE','HISTORICAL')),"horizonDays" INTEGER NOT NULL,"points" JSONB NOT NULL,"createdAt" TIMESTAMP(3) NOT NULL DEFAULT now(),"deletedAt" TIMESTAMP(3),FOREIGN KEY("tenantId","ownerId") REFERENCES "User"("tenantId","id") ON DELETE SET NULL
);
CREATE INDEX "Forecast_tenantId_metric_createdAt_idx" ON "Forecast"("tenantId","metric","createdAt");
CREATE TABLE "Goal" (
 "id" TEXT PRIMARY KEY,"tenantId" TEXT NOT NULL REFERENCES "Tenant"("id") ON DELETE CASCADE,"ownerId" TEXT,"scope" TEXT NOT NULL CHECK("scope" IN ('COMPANY','DEPARTMENT','INDIVIDUAL')),"name" TEXT NOT NULL,"metric" TEXT NOT NULL,"targetValue" DECIMAL(20,6) NOT NULL,"currentValue" DECIMAL(20,6) NOT NULL DEFAULT 0,"periodStart" TIMESTAMP(3) NOT NULL,"periodEnd" TIMESTAMP(3) NOT NULL,"status" TEXT NOT NULL DEFAULT 'ACTIVE',"deletedAt" TIMESTAMP(3),"createdAt" TIMESTAMP(3) NOT NULL DEFAULT now(),"updatedAt" TIMESTAMP(3) NOT NULL DEFAULT now(),FOREIGN KEY("tenantId","ownerId") REFERENCES "User"("tenantId","id") ON DELETE SET NULL
);
CREATE INDEX "Goal_tenantId_ownerId_status_idx" ON "Goal"("tenantId","ownerId","status");
CREATE TABLE "Scorecard" (
 "id" TEXT PRIMARY KEY,"tenantId" TEXT NOT NULL REFERENCES "Tenant"("id") ON DELETE CASCADE,"ownerId" TEXT,"name" TEXT NOT NULL,"periodStart" TIMESTAMP(3) NOT NULL,"periodEnd" TIMESTAMP(3) NOT NULL,"metrics" JSONB NOT NULL DEFAULT '{}',"deletedAt" TIMESTAMP(3),"createdAt" TIMESTAMP(3) NOT NULL DEFAULT now(),"updatedAt" TIMESTAMP(3) NOT NULL DEFAULT now(),FOREIGN KEY("tenantId","ownerId") REFERENCES "User"("tenantId","id") ON DELETE SET NULL
);
CREATE INDEX "Scorecard_tenantId_ownerId_periodStart_idx" ON "Scorecard"("tenantId","ownerId","periodStart");
CREATE TABLE "DataExport" (
 "id" TEXT PRIMARY KEY,"tenantId" TEXT NOT NULL REFERENCES "Tenant"("id") ON DELETE CASCADE,"userId" TEXT,"kind" TEXT NOT NULL,"format" TEXT NOT NULL,"status" TEXT NOT NULL DEFAULT 'PENDING',"storageKey" TEXT,"error" TEXT,"createdAt" TIMESTAMP(3) NOT NULL DEFAULT now(),"completedAt" TIMESTAMP(3),FOREIGN KEY("tenantId","userId") REFERENCES "User"("tenantId","id") ON DELETE SET NULL
);
CREATE INDEX "DataExport_tenantId_status_createdAt_idx" ON "DataExport"("tenantId","status","createdAt");
CREATE TABLE "DataImport" (
 "id" TEXT PRIMARY KEY,"tenantId" TEXT NOT NULL REFERENCES "Tenant"("id") ON DELETE CASCADE,"userId" TEXT,"kind" TEXT NOT NULL,"status" TEXT NOT NULL DEFAULT 'PENDING',"sourceKey" TEXT,"processedRows" INTEGER NOT NULL DEFAULT 0,"error" TEXT,"createdAt" TIMESTAMP(3) NOT NULL DEFAULT now(),"completedAt" TIMESTAMP(3),FOREIGN KEY("tenantId","userId") REFERENCES "User"("tenantId","id") ON DELETE SET NULL
);
CREATE INDEX "DataImport_tenantId_status_createdAt_idx" ON "DataImport"("tenantId","status","createdAt");
INSERT INTO "EventType"("id","key","description") VALUES
('evt_login','user.login','User login'),('evt_registration','user.registration','User registration'),('evt_lead_created','lead.created','Lead created'),('evt_company_created','company.created','Company created'),('evt_project_created','project.created','Project created'),('evt_task_completed','task.completed','Task completed'),('evt_proposal_sent','proposal.sent','Proposal sent'),('evt_proposal_accepted','proposal.accepted','Proposal accepted'),('evt_invoice_sent','invoice.sent','Invoice sent'),('evt_invoice_paid','invoice.paid','Invoice paid'),('evt_ticket_opened','ticket.opened','Ticket opened'),('evt_ticket_closed','ticket.closed','Ticket closed'),('evt_order_created','order.created','Order created'),('evt_order_paid','order.paid','Order paid'),('evt_plugin_installed','plugin.installed','Plugin installed'),('evt_ai_executed','ai.agent.executed','AI agent executed') ON CONFLICT DO NOTHING;
INSERT INTO "Permission"("id","key","description") VALUES ('perm_analytics_read','analytics:read','View analytics'),('perm_analytics_manage','analytics:manage','Manage analytics'),('perm_reports_export','reports:export','Export reports'),('perm_goals_manage','goals:manage','Manage goals') ON CONFLICT("key") DO NOTHING;
INSERT INTO "RolePermission"("roleId","permissionId") SELECT r."id",p."id" FROM "Role" r CROSS JOIN "Permission" p WHERE r."name"='Super Admin' AND p."key" LIKE 'analytics:%' OR r."name"='Super Admin' AND p."key" IN ('reports:export','goals:manage') ON CONFLICT DO NOTHING;
