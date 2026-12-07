import { Injectable, BadGatewayException } from '@nestjs/common';
@Injectable()
export class StripeProvider {
  async createCheckout(input:{amountCents:number;currency:string;invoiceId:string;successUrl:string;cancelUrl:string}){
    const secret=process.env.STRIPE_SECRET_KEY;if(!secret)throw new BadGatewayException('Stripe is not configured');const body=new URLSearchParams({'mode':'payment','success_url':input.successUrl,'cancel_url':input.cancelUrl,'line_items[0][price_data][currency]':input.currency,'line_items[0][price_data][unit_amount]':String(input.amountCents),'line_items[0][price_data][product_data][name]':`Invoice ${input.invoiceId}`,'line_items[0][quantity]':'1','metadata[invoiceId]':input.invoiceId});const response=await fetch('https://api.stripe.com/v1/checkout/sessions',{method:'POST',headers:{Authorization:`Bearer ${secret}`,'Content-Type':'application/x-www-form-urlencoded'},body});const result=await response.json() as {id?:string;url?:string;error?:{message?:string}};if(!response.ok||!result.url)throw new BadGatewayException(result.error?.message??'Stripe checkout failed');return{sessionId:result.id,url:result.url}}
}
