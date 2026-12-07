FROM node:22-alpine
WORKDIR /workspace
COPY . .
RUN npm install && npm run db:generate && npm run build
EXPOSE 4000
CMD ["sh","-c","npm run db:migrate && npm run db:seed && npm start"]
