CREATE TABLE "Agent" (
  "id" TEXT PRIMARY KEY,
  "tenantId" TEXT NOT NULL REFERENCES "Tenant"("id") ON DELETE CASCADE,
  "name" TEXT NOT NULL,
  "kind" TEXT NOT NULL CHECK ("kind" IN ('DISCOVERY','PROPOSAL','DOCUMENTATION','SUPPORT')),
  "provider" TEXT NOT NULL CHECK ("provider" IN ('openai','anthropic')),
  "model" TEXT NOT NULL,
  "systemPrompt" TEXT NOT NULL,
  "enabled" BOOLEAN NOT NULL DEFAULT TRUE,
  "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
  "updatedAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT "Agent_tenantId_id_key" UNIQUE ("tenantId","id")
);
CREATE INDEX "Agent_tenantId_enabled_kind_idx" ON "Agent"("tenantId","enabled","kind");
CREATE TABLE "Conversation" (
  "id" TEXT PRIMARY KEY,
  "tenantId" TEXT NOT NULL REFERENCES "Tenant"("id") ON DELETE CASCADE,
  "userId" TEXT NOT NULL,
  "agentId" TEXT,
  "title" TEXT NOT NULL,
  "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
  "updatedAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT "Conversation_tenantId_id_key" UNIQUE ("tenantId","id"),
  CONSTRAINT "Conversation_tenantId_userId_fkey" FOREIGN KEY ("tenantId","userId") REFERENCES "User"("tenantId","id") ON DELETE CASCADE,
  CONSTRAINT "Conversation_tenantId_agentId_fkey" FOREIGN KEY ("tenantId","agentId") REFERENCES "Agent"("tenantId","id") ON DELETE SET NULL
);
CREATE INDEX "Conversation_tenantId_userId_updatedAt_idx" ON "Conversation"("tenantId","userId","updatedAt");
CREATE TABLE "ConversationMessage" (
  "id" TEXT PRIMARY KEY,
  "tenantId" TEXT NOT NULL,
  "conversationId" TEXT NOT NULL,
  "role" TEXT NOT NULL CHECK ("role" IN ('system','user','assistant')),
  "content" TEXT NOT NULL,
  "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT "ConversationMessage_tenantId_conversationId_fkey" FOREIGN KEY ("tenantId","conversationId") REFERENCES "Conversation"("tenantId","id") ON DELETE CASCADE
);
CREATE INDEX "ConversationMessage_tenantId_conversationId_createdAt_idx" ON "ConversationMessage"("tenantId","conversationId","createdAt");
CREATE TABLE "AgentRun" (
  "id" TEXT PRIMARY KEY,
  "tenantId" TEXT NOT NULL REFERENCES "Tenant"("id") ON DELETE CASCADE,
  "agentId" TEXT NOT NULL,
  "conversationId" TEXT,
  "userId" TEXT NOT NULL,
  "status" TEXT NOT NULL DEFAULT 'RUNNING' CHECK ("status" IN ('RUNNING','SUCCEEDED','FAILED')),
  "input" TEXT NOT NULL,
  "output" TEXT,
  "provider" TEXT NOT NULL,
  "model" TEXT NOT NULL,
  "inputTokens" INTEGER NOT NULL DEFAULT 0,
  "outputTokens" INTEGER NOT NULL DEFAULT 0,
  "costUsd" DECIMAL(12,8) NOT NULL DEFAULT 0,
  "latencyMs" INTEGER,
  "error" TEXT,
  "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
  "completedAt" TIMESTAMP(3),
  CONSTRAINT "AgentRun_tenantId_userId_fkey" FOREIGN KEY ("tenantId","userId") REFERENCES "User"("tenantId","id") ON DELETE CASCADE,
  CONSTRAINT "AgentRun_tenantId_agentId_fkey" FOREIGN KEY ("tenantId","agentId") REFERENCES "Agent"("tenantId","id") ON DELETE RESTRICT,
  CONSTRAINT "AgentRun_tenantId_conversationId_fkey" FOREIGN KEY ("tenantId","conversationId") REFERENCES "Conversation"("tenantId","id") ON DELETE SET NULL
);
CREATE INDEX "AgentRun_tenantId_createdAt_idx" ON "AgentRun"("tenantId","createdAt");
CREATE INDEX "AgentRun_tenantId_status_idx" ON "AgentRun"("tenantId","status");
CREATE TABLE "AgentMemory" (
  "id" TEXT PRIMARY KEY,
  "tenantId" TEXT NOT NULL REFERENCES "Tenant"("id") ON DELETE CASCADE,
  "agentId" TEXT NOT NULL,
  "userId" TEXT,
  "key" TEXT NOT NULL,
  "value" TEXT NOT NULL,
  "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
  "updatedAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT "AgentMemory_tenantId_agentId_fkey" FOREIGN KEY ("tenantId","agentId") REFERENCES "Agent"("tenantId","id") ON DELETE CASCADE,
  CONSTRAINT "AgentMemory_tenantId_userId_fkey" FOREIGN KEY ("tenantId","userId") REFERENCES "User"("tenantId","id") ON DELETE CASCADE
);
CREATE UNIQUE INDEX "AgentMemory_tenantId_agentId_userId_key_key" ON "AgentMemory"("tenantId","agentId","userId","key");
CREATE TABLE "PromptTemplate" (
  "id" TEXT PRIMARY KEY,
  "tenantId" TEXT NOT NULL REFERENCES "Tenant"("id") ON DELETE CASCADE,
  "name" TEXT NOT NULL,
  "version" INTEGER NOT NULL DEFAULT 1,
  "template" TEXT NOT NULL,
  "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT "PromptTemplate_tenantId_name_version_key" UNIQUE ("tenantId","name","version")
);
INSERT INTO "Permission" ("id","key","description") VALUES
('perm_ai_agents_read','ai.agents.read','List AI agents'),
('perm_ai_runs_create','ai.runs.create','Execute AI agents'),
('perm_ai_runs_read','ai.runs.read','Read AI runs'),
('perm_ai_conversations_read','ai.conversations.read','Read own conversations'),
('perm_ai_memory_manage','ai.memory.manage','Manage agent memory')
ON CONFLICT ("key") DO NOTHING;
INSERT INTO "RolePermission" ("roleId","permissionId") SELECT r."id",p."id" FROM "Role" r CROSS JOIN "Permission" p WHERE r."name"='Super Admin' AND p."key" LIKE 'ai.%' ON CONFLICT DO NOTHING;
