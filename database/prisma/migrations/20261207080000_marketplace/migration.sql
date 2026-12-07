CREATE TABLE "DeveloperAccount" (
  "id" TEXT PRIMARY KEY, "tenantId" TEXT NOT NULL REFERENCES "Tenant"("id") ON DELETE CASCADE,
  "userId" TEXT NOT NULL, "displayName" TEXT NOT NULL, "website" TEXT, "verifiedAt" TIMESTAMP(3), "apiKeyHash" TEXT,
  "deletedAt" TIMESTAMP(3), "createdAt" TIMESTAMP(3) NOT NULL DEFAULT now(), "updatedAt" TIMESTAMP(3) NOT NULL DEFAULT now(),
  UNIQUE("tenantId","id"), UNIQUE("tenantId","userId"),
  FOREIGN KEY("tenantId","userId") REFERENCES "User"("tenantId","id") ON DELETE CASCADE
);
CREATE TABLE "PublisherProfile" (
  "id" TEXT PRIMARY KEY, "tenantId" TEXT NOT NULL REFERENCES "Tenant"("id") ON DELETE CASCADE,
  "developerId" TEXT NOT NULL, "name" TEXT NOT NULL, "description" TEXT, "supportUrl" TEXT, "verifiedAt" TIMESTAMP(3), "deletedAt" TIMESTAMP(3),
  "createdAt" TIMESTAMP(3) NOT NULL DEFAULT now(), "updatedAt" TIMESTAMP(3) NOT NULL DEFAULT now(),
  UNIQUE("tenantId","id"), UNIQUE("tenantId","developerId"),
  FOREIGN KEY("tenantId","developerId") REFERENCES "DeveloperAccount"("tenantId","id") ON DELETE CASCADE
);
CREATE TABLE "PluginCategory" (
 "id" TEXT PRIMARY KEY,"name" TEXT NOT NULL UNIQUE,"slug" TEXT NOT NULL UNIQUE,"description" TEXT,"createdAt" TIMESTAMP(3) NOT NULL DEFAULT now()
);
CREATE TABLE "Plugin" (
 "id" TEXT PRIMARY KEY,"publisherTenantId" TEXT NOT NULL,"publisherId" TEXT NOT NULL,"categoryId" TEXT,
 "name" TEXT NOT NULL,"slug" TEXT NOT NULL,"summary" TEXT NOT NULL,"description" TEXT NOT NULL,"version" TEXT NOT NULL DEFAULT '1.0.0',
 "price" DECIMAL(14,2) NOT NULL DEFAULT 0,"status" TEXT NOT NULL DEFAULT 'DRAFT' CHECK("status" IN ('DRAFT','REVIEW','PUBLISHED','SUSPENDED','DEPRECATED')),
 "icon" TEXT,"banner" TEXT,"documentationUrl" TEXT,"supportUrl" TEXT,"signature" TEXT,"deletedAt" TIMESTAMP(3),
 "createdAt" TIMESTAMP(3) NOT NULL DEFAULT now(),"updatedAt" TIMESTAMP(3) NOT NULL DEFAULT now(), UNIQUE("id"),
 FOREIGN KEY("publisherTenantId","publisherId") REFERENCES "PublisherProfile"("tenantId","id") ON DELETE RESTRICT,
 FOREIGN KEY("categoryId") REFERENCES "PluginCategory"("id") ON DELETE SET NULL
);
CREATE UNIQUE INDEX "Plugin_publisherTenantId_slug_key" ON "Plugin"("publisherTenantId","slug");
CREATE INDEX "Plugin_status_categoryId_idx" ON "Plugin"("status","categoryId"); CREATE INDEX "Plugin_publisherId_idx" ON "Plugin"("publisherId"); CREATE INDEX "Plugin_deletedAt_idx" ON "Plugin"("deletedAt");
CREATE TABLE "PluginVersion" (
 "id" TEXT PRIMARY KEY,"pluginId" TEXT NOT NULL REFERENCES "Plugin"("id") ON DELETE CASCADE,"version" TEXT NOT NULL,"changelog" TEXT NOT NULL DEFAULT '',
 "downloadUrl" TEXT NOT NULL,"minimumCoreVersion" TEXT,"maximumCoreVersion" TEXT,"signature" TEXT NOT NULL,"publishedAt" TIMESTAMP(3),"deletedAt" TIMESTAMP(3),"createdAt" TIMESTAMP(3) NOT NULL DEFAULT now(),
 UNIQUE("pluginId","version"), UNIQUE("id","pluginId")
);
CREATE INDEX "PluginVersion_pluginId_publishedAt_idx" ON "PluginVersion"("pluginId","publishedAt");
CREATE TABLE "PluginInstall" (
 "id" TEXT PRIMARY KEY,"tenantId" TEXT NOT NULL REFERENCES "Tenant"("id") ON DELETE CASCADE,"pluginId" TEXT NOT NULL REFERENCES "Plugin"("id") ON DELETE RESTRICT,
 "versionId" TEXT NOT NULL,"installedAt" TIMESTAMP(3) NOT NULL DEFAULT now(),"enabled" BOOLEAN NOT NULL DEFAULT true,"settings" JSONB NOT NULL DEFAULT '{}',"deletedAt" TIMESTAMP(3),"updatedAt" TIMESTAMP(3) NOT NULL DEFAULT now(),
 UNIQUE("tenantId","pluginId"), FOREIGN KEY("versionId","pluginId") REFERENCES "PluginVersion"("id","pluginId") ON DELETE RESTRICT
);
CREATE INDEX "PluginInstall_tenantId_pluginId_idx" ON "PluginInstall"("tenantId","pluginId"); CREATE INDEX "PluginInstall_pluginId_enabled_idx" ON "PluginInstall"("pluginId","enabled");
CREATE TABLE "PluginReview" (
 "id" TEXT PRIMARY KEY,"tenantId" TEXT NOT NULL REFERENCES "Tenant"("id") ON DELETE CASCADE,"pluginId" TEXT NOT NULL REFERENCES "Plugin"("id") ON DELETE CASCADE,
 "userId" TEXT NOT NULL,"rating" INTEGER NOT NULL CHECK("rating" BETWEEN 1 AND 5),"review" TEXT NOT NULL,"approved" BOOLEAN NOT NULL DEFAULT false,"deletedAt" TIMESTAMP(3),"createdAt" TIMESTAMP(3) NOT NULL DEFAULT now(),
 FOREIGN KEY("tenantId","userId") REFERENCES "User"("tenantId","id") ON DELETE CASCADE
);
CREATE INDEX "PluginReview_pluginId_approved_createdAt_idx" ON "PluginReview"("pluginId","approved","createdAt");
CREATE TABLE "Theme" (
 "id" TEXT PRIMARY KEY,"publisherId" TEXT NOT NULL REFERENCES "PublisherProfile"("id") ON DELETE RESTRICT,"name" TEXT NOT NULL,"slug" TEXT NOT NULL UNIQUE,"description" TEXT NOT NULL,
 "price" DECIMAL(14,2) NOT NULL DEFAULT 0,"status" TEXT NOT NULL DEFAULT 'DRAFT' CHECK("status" IN ('DRAFT','REVIEW','PUBLISHED','SUSPENDED')),
 "previewUrl" TEXT,"version" TEXT NOT NULL DEFAULT '1.0.0',"deletedAt" TIMESTAMP(3),"createdAt" TIMESTAMP(3) NOT NULL DEFAULT now(),"updatedAt" TIMESTAMP(3) NOT NULL DEFAULT now()
);
CREATE TABLE "ThemeInstall" (
 "id" TEXT PRIMARY KEY,"tenantId" TEXT NOT NULL REFERENCES "Tenant"("id") ON DELETE CASCADE,"themeId" TEXT NOT NULL REFERENCES "Theme"("id") ON DELETE CASCADE,
 "active" BOOLEAN NOT NULL DEFAULT false,"installedAt" TIMESTAMP(3) NOT NULL DEFAULT now(),"settings" JSONB NOT NULL DEFAULT '{}',"deletedAt" TIMESTAMP(3), UNIQUE("tenantId","themeId")
);
CREATE INDEX "ThemeInstall_tenantId_active_idx" ON "ThemeInstall"("tenantId","active");
CREATE TABLE "Template" (
 "id" TEXT PRIMARY KEY,"publisherId" TEXT REFERENCES "PublisherProfile"("id") ON DELETE SET NULL,"name" TEXT NOT NULL,"slug" TEXT NOT NULL UNIQUE,
 "kind" TEXT NOT NULL CHECK("kind" IN ('WEBSITE','PROJECT','PROPOSAL','INVOICE','AI_AGENT')),"content" JSONB NOT NULL,"price" DECIMAL(14,2) NOT NULL DEFAULT 0,
 "published" BOOLEAN NOT NULL DEFAULT false,"deletedAt" TIMESTAMP(3),"createdAt" TIMESTAMP(3) NOT NULL DEFAULT now(),"updatedAt" TIMESTAMP(3) NOT NULL DEFAULT now()
);
CREATE INDEX "Template_kind_published_idx" ON "Template"("kind","published");
CREATE TABLE "WorkflowTemplate" (
 "id" TEXT PRIMARY KEY,"templateId" TEXT NOT NULL UNIQUE REFERENCES "Template"("id") ON DELETE CASCADE,"trigger" TEXT NOT NULL,"definition" JSONB NOT NULL,"createdAt" TIMESTAMP(3) NOT NULL DEFAULT now()
);
CREATE TABLE "Integration" (
 "id" TEXT PRIMARY KEY,"provider" TEXT NOT NULL,"name" TEXT NOT NULL,"authType" TEXT NOT NULL,"version" TEXT NOT NULL,"capabilities" JSONB NOT NULL DEFAULT '[]',"docsUrl" TEXT,
 "enabled" BOOLEAN NOT NULL DEFAULT true,"deletedAt" TIMESTAMP(3),"createdAt" TIMESTAMP(3) NOT NULL DEFAULT now(), UNIQUE("provider")
);
CREATE TABLE "MarketplaceOrder" (
 "id" TEXT PRIMARY KEY,"tenantId" TEXT NOT NULL REFERENCES "Tenant"("id") ON DELETE CASCADE,"buyerId" TEXT NOT NULL,"productType" TEXT NOT NULL CHECK("productType" IN ('PLUGIN','THEME','TEMPLATE','AGENT','INTEGRATION')),
 "productId" TEXT NOT NULL,"amount" DECIMAL(14,2) NOT NULL,"currency" TEXT NOT NULL DEFAULT 'USD',"status" TEXT NOT NULL DEFAULT 'PENDING' CHECK("status" IN ('PENDING','PAID','REFUNDED','CANCELLED')),
 "billingType" TEXT NOT NULL DEFAULT 'ONE_TIME' CHECK("billingType" IN ('FREE','ONE_TIME','SUBSCRIPTION','TRIAL')),"createdAt" TIMESTAMP(3) NOT NULL DEFAULT now(),"updatedAt" TIMESTAMP(3) NOT NULL DEFAULT now(),
 FOREIGN KEY("tenantId","buyerId") REFERENCES "User"("tenantId","id") ON DELETE RESTRICT
);
CREATE INDEX "MarketplaceOrder_tenantId_status_createdAt_idx" ON "MarketplaceOrder"("tenantId","status","createdAt");
CREATE TABLE "MarketplaceTransaction" (
 "id" TEXT PRIMARY KEY,"tenantId" TEXT NOT NULL REFERENCES "Tenant"("id") ON DELETE CASCADE,"orderId" TEXT NOT NULL REFERENCES "MarketplaceOrder"("id") ON DELETE CASCADE,
 "publisherId" TEXT NOT NULL REFERENCES "PublisherProfile"("id") ON DELETE RESTRICT,"type" TEXT NOT NULL CHECK("type" IN ('CHARGE','REFUND','PAYOUT')),
 "amount" DECIMAL(14,2) NOT NULL,"provider" TEXT NOT NULL,"providerReference" TEXT,"createdAt" TIMESTAMP(3) NOT NULL DEFAULT now()
);
CREATE INDEX "MarketplaceTransaction_tenantId_orderId_idx" ON "MarketplaceTransaction"("tenantId","orderId");
CREATE INDEX "MarketplaceTransaction_publisherId_createdAt_idx" ON "MarketplaceTransaction"("publisherId","createdAt");
INSERT INTO "PluginCategory"("id","name","slug") VALUES ('cat-productivity','Productivity','productivity'),('cat-sales','Sales','sales'),('cat-support','Support','support'),('cat-marketing','Marketing','marketing'),('cat-integrations','Integrations','integrations') ON CONFLICT DO NOTHING;
INSERT INTO "Integration"("id","provider","name","authType","version","capabilities","docsUrl") VALUES
('int-m365','microsoft365','Microsoft 365','oauth2','v1','["mail","calendar","files"]','https://learn.microsoft.com/graph/'),('int-google','google-workspace','Google Workspace','oauth2','v1','["mail","calendar","drive"]','https://developers.google.com/workspace'),('int-slack','slack','Slack','oauth2','v1','["messaging","notifications"]','https://api.slack.com/'),('int-stripe','stripe','Stripe','api_key','v1','["payments","billing"]','https://docs.stripe.com/'),('int-quickbooks','quickbooks','QuickBooks','oauth2','v3','["accounting"]','https://developer.intuit.com/'),('int-hubspot','hubspot','HubSpot','oauth2','v3','["crm","marketing"]','https://developers.hubspot.com/'),('int-salesforce','salesforce','Salesforce','oauth2','v1','["crm"]','https://developer.salesforce.com/'),('int-shopify','shopify','Shopify','oauth2','v1','["ecommerce"]','https://shopify.dev/'),('int-twilio','twilio','Twilio','api_key','v1','["sms","voice"]','https://www.twilio.com/docs'),('int-mailchimp','mailchimp','Mailchimp','oauth2','v3','["email_marketing"]','https://mailchimp.com/developer/'),('int-zapier','zapier','Zapier','oauth2','v1','["automation"]','https://platform.zapier.com/') ON CONFLICT DO NOTHING;
