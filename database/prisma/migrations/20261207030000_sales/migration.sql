CREATE TABLE "Proposal" (
  "id" TEXT NOT NULL, "tenantId" TEXT NOT NULL, "companyId" TEXT, "contactId" TEXT, "createdById" TEXT NOT NULL,
  "title" TEXT NOT NULL, "content" TEXT NOT NULL, "amount" DECIMAL(14,2), "currency" TEXT NOT NULL DEFAULT 'USD',
  "status" TEXT NOT NULL DEFAULT 'DRAFT', "sentAt" TIMESTAMP(3), "viewedAt" TIMESTAMP(3), "decidedAt" TIMESTAMP(3), "expiresAt" TIMESTAMP(3),
  "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP, "updatedAt" TIMESTAMP(3) NOT NULL,
  CONSTRAINT "Proposal_pkey" PRIMARY KEY ("id"), CONSTRAINT "Proposal_tenantId_fkey" FOREIGN KEY ("tenantId") REFERENCES "Tenant"("id") ON DELETE CASCADE,
  CONSTRAINT "Proposal_tenantId_companyId_fkey" FOREIGN KEY ("tenantId","companyId") REFERENCES "Company"("tenantId","id") ON DELETE SET NULL,
  CONSTRAINT "Proposal_tenantId_contactId_fkey" FOREIGN KEY ("tenantId","contactId") REFERENCES "Contact"("tenantId","id") ON DELETE SET NULL,
  CONSTRAINT "Proposal_tenantId_createdById_fkey" FOREIGN KEY ("tenantId","createdById") REFERENCES "User"("tenantId","id") ON DELETE RESTRICT
);
CREATE UNIQUE INDEX "Proposal_tenantId_id_key" ON "Proposal"("tenantId","id"); CREATE INDEX "Proposal_tenantId_status_createdAt_idx" ON "Proposal"("tenantId","status","createdAt"); CREATE INDEX "Proposal_tenantId_companyId_idx" ON "Proposal"("tenantId","companyId"); CREATE INDEX "Proposal_tenantId_contactId_idx" ON "Proposal"("tenantId","contactId");
CREATE TABLE "Contract" (
  "id" TEXT NOT NULL, "tenantId" TEXT NOT NULL, "proposalId" TEXT, "companyId" TEXT, "contactId" TEXT, "createdById" TEXT NOT NULL,
  "title" TEXT NOT NULL, "content" TEXT NOT NULL, "status" TEXT NOT NULL DEFAULT 'DRAFT', "documentKey" TEXT, "signatureRequestId" TEXT, "signedAt" TIMESTAMP(3), "expiresAt" TIMESTAMP(3),
  "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP, "updatedAt" TIMESTAMP(3) NOT NULL,
  CONSTRAINT "Contract_pkey" PRIMARY KEY ("id"), CONSTRAINT "Contract_tenantId_fkey" FOREIGN KEY ("tenantId") REFERENCES "Tenant"("id") ON DELETE CASCADE,
  CONSTRAINT "Contract_tenantId_proposalId_fkey" FOREIGN KEY ("tenantId","proposalId") REFERENCES "Proposal"("tenantId","id") ON DELETE SET NULL,
  CONSTRAINT "Contract_tenantId_companyId_fkey" FOREIGN KEY ("tenantId","companyId") REFERENCES "Company"("tenantId","id") ON DELETE SET NULL,
  CONSTRAINT "Contract_tenantId_contactId_fkey" FOREIGN KEY ("tenantId","contactId") REFERENCES "Contact"("tenantId","id") ON DELETE SET NULL,
  CONSTRAINT "Contract_tenantId_createdById_fkey" FOREIGN KEY ("tenantId","createdById") REFERENCES "User"("tenantId","id") ON DELETE RESTRICT
);
CREATE UNIQUE INDEX "Contract_tenantId_id_key" ON "Contract"("tenantId","id"); CREATE INDEX "Contract_tenantId_status_createdAt_idx" ON "Contract"("tenantId","status","createdAt"); CREATE INDEX "Contract_tenantId_companyId_idx" ON "Contract"("tenantId","companyId"); CREATE INDEX "Contract_tenantId_proposalId_idx" ON "Contract"("tenantId","proposalId");
