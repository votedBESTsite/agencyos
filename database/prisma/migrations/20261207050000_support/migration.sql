CREATE TABLE "Ticket" (
  "id" TEXT PRIMARY KEY,
  "tenantId" TEXT NOT NULL REFERENCES "Tenant"("id") ON DELETE CASCADE,
  "requesterId" TEXT NOT NULL,
  "assigneeId" TEXT,
  "number" BIGSERIAL,
  "subject" TEXT NOT NULL,
  "description" TEXT NOT NULL,
  "type" TEXT NOT NULL CHECK ("type" IN ('TECHNICAL','BILLING','FEATURE_REQUEST','BUG','EMERGENCY')),
  "status" TEXT NOT NULL DEFAULT 'OPEN' CHECK ("status" IN ('OPEN','PENDING','RESOLVED','CLOSED')),
  "priority" TEXT NOT NULL DEFAULT 'NORMAL' CHECK ("priority" IN ('LOW','NORMAL','HIGH','URGENT')),
  "responseDueAt" TIMESTAMP(3) NOT NULL,
  "resolutionDueAt" TIMESTAMP(3) NOT NULL,
  "firstRespondedAt" TIMESTAMP(3),
  "resolvedAt" TIMESTAMP(3),
  "escalationLevel" INTEGER NOT NULL DEFAULT 0,
  "csatScore" INTEGER CHECK ("csatScore" BETWEEN 1 AND 5),
  "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
  "updatedAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT "Ticket_tenantId_requesterId_fkey" FOREIGN KEY ("tenantId","requesterId") REFERENCES "User"("tenantId","id") ON DELETE RESTRICT,
  CONSTRAINT "Ticket_tenantId_assigneeId_fkey" FOREIGN KEY ("tenantId","assigneeId") REFERENCES "User"("tenantId","id") ON DELETE SET NULL
);
CREATE UNIQUE INDEX "Ticket_tenantId_id_key" ON "Ticket"("tenantId","id");
CREATE INDEX "Ticket_tenantId_status_createdAt_idx" ON "Ticket"("tenantId","status","createdAt");
CREATE INDEX "Ticket_tenantId_assigneeId_status_idx" ON "Ticket"("tenantId","assigneeId","status");
CREATE INDEX "Ticket_tenantId_type_priority_idx" ON "Ticket"("tenantId","type","priority");
CREATE INDEX "Ticket_tenantId_responseDueAt_idx" ON "Ticket"("tenantId","responseDueAt");
CREATE INDEX "Ticket_tenantId_resolutionDueAt_idx" ON "Ticket"("tenantId","resolutionDueAt");
CREATE TABLE "TicketComment" (
  "id" TEXT PRIMARY KEY,
  "tenantId" TEXT NOT NULL,
  "ticketId" TEXT NOT NULL,
  "authorId" TEXT NOT NULL,
  "body" TEXT NOT NULL,
  "isInternal" BOOLEAN NOT NULL DEFAULT FALSE,
  "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT "TicketComment_tenantId_ticketId_fkey" FOREIGN KEY ("tenantId","ticketId") REFERENCES "Ticket"("tenantId","id") ON DELETE CASCADE,
  CONSTRAINT "TicketComment_tenantId_authorId_fkey" FOREIGN KEY ("tenantId","authorId") REFERENCES "User"("tenantId","id") ON DELETE RESTRICT
);
CREATE INDEX "TicketComment_tenantId_ticketId_createdAt_idx" ON "TicketComment"("tenantId","ticketId","createdAt");
CREATE TABLE "KnowledgeArticle" (
  "id" TEXT PRIMARY KEY,
  "tenantId" TEXT NOT NULL REFERENCES "Tenant"("id") ON DELETE CASCADE,
  "authorId" TEXT NOT NULL,
  "title" TEXT NOT NULL,
  "slug" TEXT NOT NULL,
  "content" TEXT NOT NULL,
  "category" TEXT,
  "published" BOOLEAN NOT NULL DEFAULT FALSE,
  "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
  "updatedAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT "KnowledgeArticle_tenantId_authorId_fkey" FOREIGN KEY ("tenantId","authorId") REFERENCES "User"("tenantId","id") ON DELETE RESTRICT
);
CREATE UNIQUE INDEX "KnowledgeArticle_tenantId_slug_key" ON "KnowledgeArticle"("tenantId","slug");
CREATE INDEX "KnowledgeArticle_tenantId_published_category_idx" ON "KnowledgeArticle"("tenantId","published","category");
CREATE INDEX "KnowledgeArticle_tenantId_updatedAt_idx" ON "KnowledgeArticle"("tenantId","updatedAt");
INSERT INTO "Permission" ("id","key","description") VALUES
('perm_support_tickets_read','support.tickets.read','Read tenant tickets'),
('perm_support_tickets_create','support.tickets.create','Create tickets'),
('perm_support_tickets_update','support.tickets.update','Update and assign tickets'),
('perm_support_tickets_escalate','support.tickets.escalate','Escalate tickets'),
('perm_support_comments_create','support.comments.create','Add ticket comments'),
('perm_support_knowledge_read','support.knowledge.read','Read knowledge base'),
('perm_support_knowledge_manage','support.knowledge.manage','Manage knowledge base articles')
ON CONFLICT ("key") DO NOTHING;
INSERT INTO "RolePermission" ("roleId","permissionId")
SELECT r."id",p."id" FROM "Role" r CROSS JOIN "Permission" p
WHERE r."name"='Super Admin' AND p."key" LIKE 'support.%'
ON CONFLICT DO NOTHING;
