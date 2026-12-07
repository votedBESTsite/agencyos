export interface EmailMessageEntity{id:string;tenantId:string;recipient:string;subject:string;html:string;status:string;attempt:number;sentAt:Date|null}
export interface SmsMessageEntity{id:string;tenantId:string;toNumber:string;body:string;direction:string;status:string}
export interface NotificationEntity{id:string;tenantId:string;userId:string;type:string;title:string;body:string;readAt:Date|null}
export interface ChatMessageEntity{id:string;tenantId:string;channelId:string;senderId:string;body:string;createdAt:Date}
