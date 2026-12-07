export interface ProductCategoryEntity{id:string;tenantId:string;parentId:string|null;name:string;slug:string;deletedAt:Date|null}
export interface CartEntity{id:string;tenantId:string;customerId:string|null;guestToken:string|null;currency:string}
export interface ShipmentEntity{id:string;tenantId:string;orderId:string;provider:string;trackingNumber:string|null;status:string}
