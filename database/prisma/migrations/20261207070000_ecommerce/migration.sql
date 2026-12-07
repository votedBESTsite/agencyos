-- E-commerce tables use tenant-scoped composite keys for all cross-record references.
CREATE TABLE "ProductCategory" (
  "id" TEXT PRIMARY KEY, "tenantId" TEXT NOT NULL REFERENCES "Tenant"("id") ON DELETE CASCADE,
  "parentId" TEXT, "name" TEXT NOT NULL, "slug" TEXT NOT NULL, "description" TEXT,
  "deletedAt" TIMESTAMP(3), "createdAt" TIMESTAMP(3) NOT NULL DEFAULT now(), "updatedAt" TIMESTAMP(3) NOT NULL DEFAULT now(),
  UNIQUE("tenantId","id"), UNIQUE("tenantId","slug"),
  FOREIGN KEY("tenantId","parentId") REFERENCES "ProductCategory"("tenantId","id") ON DELETE SET NULL
);
CREATE INDEX "ProductCategory_tenantId_parentId_idx" ON "ProductCategory"("tenantId","parentId");
CREATE TABLE "Product" (
  "id" TEXT PRIMARY KEY, "tenantId" TEXT NOT NULL REFERENCES "Tenant"("id") ON DELETE CASCADE,
  "categoryId" TEXT, "name" TEXT NOT NULL, "slug" TEXT NOT NULL, "sku" TEXT NOT NULL, "description" TEXT, "shortDescription" TEXT,
  "price" DECIMAL(14,2) NOT NULL, "cost" DECIMAL(14,2), "status" TEXT NOT NULL DEFAULT 'DRAFT', "isDigital" BOOLEAN NOT NULL DEFAULT false,
  "weight" DECIMAL(10,3), "seoTitle" TEXT, "seoDescription" TEXT, "deletedAt" TIMESTAMP(3), "createdAt" TIMESTAMP(3) NOT NULL DEFAULT now(), "updatedAt" TIMESTAMP(3) NOT NULL DEFAULT now(),
  UNIQUE("tenantId","id"), UNIQUE("tenantId","slug"), UNIQUE("tenantId","sku"),
  FOREIGN KEY("tenantId","categoryId") REFERENCES "ProductCategory"("tenantId","id") ON DELETE SET NULL
);
CREATE INDEX "Product_tenantId_status_idx" ON "Product"("tenantId","status"); CREATE INDEX "Product_tenantId_categoryId_idx" ON "Product"("tenantId","categoryId"); CREATE INDEX "Product_tenantId_name_idx" ON "Product"("tenantId","name");
CREATE TABLE "ProductVariant" (
  "id" TEXT PRIMARY KEY, "tenantId" TEXT NOT NULL, "productId" TEXT NOT NULL, "name" TEXT NOT NULL, "sku" TEXT NOT NULL,
  "price" DECIMAL(14,2), "options" JSONB NOT NULL DEFAULT '{}', "deletedAt" TIMESTAMP(3), "createdAt" TIMESTAMP(3) NOT NULL DEFAULT now(), "updatedAt" TIMESTAMP(3) NOT NULL DEFAULT now(),
  UNIQUE("tenantId","id"), UNIQUE("tenantId","sku"), FOREIGN KEY("tenantId","productId") REFERENCES "Product"("tenantId","id") ON DELETE CASCADE
);
CREATE INDEX "ProductVariant_tenantId_productId_idx" ON "ProductVariant"("tenantId","productId");
CREATE TABLE "Inventory" (
  "id" TEXT PRIMARY KEY, "tenantId" TEXT NOT NULL, "productId" TEXT NOT NULL, "variantId" TEXT,
  "quantityOnHand" INTEGER NOT NULL DEFAULT 0 CHECK("quantityOnHand">=0), "quantityReserved" INTEGER NOT NULL DEFAULT 0 CHECK("quantityReserved">=0), "reorderLevel" INTEGER NOT NULL DEFAULT 0,
  "updatedAt" TIMESTAMP(3) NOT NULL DEFAULT now(), UNIQUE("tenantId","id"), UNIQUE("tenantId","productId","variantId"),
  FOREIGN KEY("tenantId","productId") REFERENCES "Product"("tenantId","id") ON DELETE CASCADE,
  FOREIGN KEY("tenantId","variantId") REFERENCES "ProductVariant"("tenantId","id") ON DELETE CASCADE
);
CREATE INDEX "Inventory_tenantId_productId_idx" ON "Inventory"("tenantId","productId");
CREATE TABLE "InventoryMovement" (
  "id" TEXT PRIMARY KEY, "tenantId" TEXT NOT NULL, "productId" TEXT NOT NULL, "variantId" TEXT, "actorId" TEXT,
  "delta" INTEGER NOT NULL, "reason" TEXT NOT NULL, "createdAt" TIMESTAMP(3) NOT NULL DEFAULT now(),
  FOREIGN KEY("tenantId","productId") REFERENCES "Product"("tenantId","id") ON DELETE CASCADE
);
CREATE INDEX "InventoryMovement_tenantId_productId_createdAt_idx" ON "InventoryMovement"("tenantId","productId","createdAt");
CREATE TABLE "Coupon" (
  "id" TEXT PRIMARY KEY, "tenantId" TEXT NOT NULL REFERENCES "Tenant"("id") ON DELETE CASCADE, "code" TEXT NOT NULL, "kind" TEXT NOT NULL CHECK("kind" IN ('PERCENTAGE','FIXED','FREE_SHIPPING')),
  "value" DECIMAL(14,2) NOT NULL DEFAULT 0, "expiresAt" TIMESTAMP(3), "usageLimit" INTEGER, "usageCount" INTEGER NOT NULL DEFAULT 0, "isActive" BOOLEAN NOT NULL DEFAULT true,
  "deletedAt" TIMESTAMP(3), "createdAt" TIMESTAMP(3) NOT NULL DEFAULT now(), UNIQUE("tenantId","code"), UNIQUE("tenantId","id")
);
CREATE TABLE "Cart" (
  "id" TEXT PRIMARY KEY, "tenantId" TEXT NOT NULL REFERENCES "Tenant"("id") ON DELETE CASCADE, "customerId" TEXT, "guestToken" TEXT,
  "couponId" TEXT, "currency" TEXT NOT NULL DEFAULT 'USD', "deletedAt" TIMESTAMP(3), "createdAt" TIMESTAMP(3) NOT NULL DEFAULT now(), "updatedAt" TIMESTAMP(3) NOT NULL DEFAULT now(),
  UNIQUE("tenantId","id"), FOREIGN KEY("tenantId","couponId") REFERENCES "Coupon"("tenantId","id") ON DELETE SET NULL
);
CREATE INDEX "Cart_tenantId_customerId_idx" ON "Cart"("tenantId","customerId");
CREATE TABLE "CartItem" (
  "id" TEXT PRIMARY KEY, "tenantId" TEXT NOT NULL, "cartId" TEXT NOT NULL, "productId" TEXT NOT NULL, "variantId" TEXT,
  "quantity" INTEGER NOT NULL CHECK("quantity">0), "unitPrice" DECIMAL(14,2) NOT NULL, "createdAt" TIMESTAMP(3) NOT NULL DEFAULT now(), "updatedAt" TIMESTAMP(3) NOT NULL DEFAULT now(),
  UNIQUE("tenantId","cartId","productId","variantId"), FOREIGN KEY("tenantId","cartId") REFERENCES "Cart"("tenantId","id") ON DELETE CASCADE,
  FOREIGN KEY("tenantId","productId") REFERENCES "Product"("tenantId","id") ON DELETE RESTRICT
);
CREATE INDEX "CartItem_tenantId_productId_idx" ON "CartItem"("tenantId","productId");
CREATE TABLE "EcommerceOrder" (
  "id" TEXT PRIMARY KEY, "tenantId" TEXT NOT NULL REFERENCES "Tenant"("id") ON DELETE CASCADE, "orderNumber" TEXT NOT NULL,
  "customerId" TEXT, "customerEmail" TEXT NOT NULL, "status" TEXT NOT NULL DEFAULT 'PENDING', "currency" TEXT NOT NULL DEFAULT 'USD',
  "subtotal" DECIMAL(14,2) NOT NULL, "tax" DECIMAL(14,2) NOT NULL DEFAULT 0, "discount" DECIMAL(14,2) NOT NULL DEFAULT 0, "shipping" DECIMAL(14,2) NOT NULL DEFAULT 0, "total" DECIMAL(14,2) NOT NULL,
  "billingAddress" JSONB NOT NULL, "shippingAddress" JSONB NOT NULL, "shippingMethod" TEXT, "paymentMethod" TEXT, "paymentStatus" TEXT NOT NULL DEFAULT 'PENDING', "transactionId" TEXT,
  "invoiceId" TEXT, "deletedAt" TIMESTAMP(3), "createdAt" TIMESTAMP(3) NOT NULL DEFAULT now(), "updatedAt" TIMESTAMP(3) NOT NULL DEFAULT now(),
  UNIQUE("tenantId","id"), UNIQUE("tenantId","orderNumber"), FOREIGN KEY("tenantId","invoiceId") REFERENCES "Invoice"("tenantId","id") ON DELETE SET NULL
);
CREATE INDEX "EcommerceOrder_tenantId_status_idx" ON "EcommerceOrder"("tenantId","status"); CREATE INDEX "EcommerceOrder_tenantId_customerId_createdAt_idx" ON "EcommerceOrder"("tenantId","customerId","createdAt");
CREATE TABLE "OrderItem" (
  "id" TEXT PRIMARY KEY, "tenantId" TEXT NOT NULL, "orderId" TEXT NOT NULL, "productId" TEXT NOT NULL, "variantId" TEXT, "name" TEXT NOT NULL,
  "sku" TEXT NOT NULL, "quantity" INTEGER NOT NULL CHECK("quantity">0), "unitPrice" DECIMAL(14,2) NOT NULL, "total" DECIMAL(14,2) NOT NULL,
  FOREIGN KEY("tenantId","orderId") REFERENCES "EcommerceOrder"("tenantId","id") ON DELETE CASCADE,
  FOREIGN KEY("tenantId","productId") REFERENCES "Product"("tenantId","id") ON DELETE RESTRICT
);
CREATE INDEX "OrderItem_tenantId_orderId_idx" ON "OrderItem"("tenantId","orderId");
CREATE TABLE "Shipment" (
  "id" TEXT PRIMARY KEY, "tenantId" TEXT NOT NULL, "orderId" TEXT NOT NULL, "provider" TEXT NOT NULL, "trackingNumber" TEXT,
  "status" TEXT NOT NULL DEFAULT 'PENDING', "shippedAt" TIMESTAMP(3), "deliveredAt" TIMESTAMP(3), "createdAt" TIMESTAMP(3) NOT NULL DEFAULT now(), "updatedAt" TIMESTAMP(3) NOT NULL DEFAULT now(),
  FOREIGN KEY("tenantId","orderId") REFERENCES "EcommerceOrder"("tenantId","id") ON DELETE CASCADE
);
CREATE INDEX "Shipment_tenantId_orderId_idx" ON "Shipment"("tenantId","orderId"); CREATE INDEX "Shipment_tenantId_status_idx" ON "Shipment"("tenantId","status");
CREATE TABLE "ProductReview" (
  "id" TEXT PRIMARY KEY, "tenantId" TEXT NOT NULL, "productId" TEXT NOT NULL, "customerId" TEXT, "rating" INTEGER NOT NULL CHECK("rating" BETWEEN 1 AND 5),
  "title" TEXT NOT NULL, "review" TEXT NOT NULL, "approved" BOOLEAN NOT NULL DEFAULT false, "deletedAt" TIMESTAMP(3), "createdAt" TIMESTAMP(3) NOT NULL DEFAULT now(),
  FOREIGN KEY("tenantId","productId") REFERENCES "Product"("tenantId","id") ON DELETE CASCADE
);
CREATE INDEX "ProductReview_tenantId_productId_approved_idx" ON "ProductReview"("tenantId","productId","approved");
CREATE TABLE "TaxRate" (
  "id" TEXT PRIMARY KEY, "tenantId" TEXT NOT NULL REFERENCES "Tenant"("id") ON DELETE CASCADE, "country" TEXT NOT NULL, "region" TEXT NOT NULL,
  "rate" DECIMAL(8,6) NOT NULL CHECK("rate">=0), "active" BOOLEAN NOT NULL DEFAULT true, UNIQUE("tenantId","country","region")
);
