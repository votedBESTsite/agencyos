# AgencyOS

Multi-tenant identity API (NestJS, Prisma, PostgreSQL).

## Local start

Install Node.js 22 and npm. Set `DATABASE_URL` and a random `JWT_SECRET` of at least 32 characters, then run `npm install`, `npm run db:generate`, `npm run db:migrate`, `npm run db:seed`, `npm run build`, and `npm start`. Swagger UI is served at `/api/docs`.

For Docker, run `docker compose up --build`; the compose stack starts PostgreSQL, applies migrations and seeds the local default admin. Change the local seed password and JWT secret outside development.

Identity endpoints are prefixed with `/api`. Login requires `x-tenant-id` set to the tenant ID or slug. Registration creates an isolated workspace. Non-production responses expose verification/reset tokens for local testing; production deployments must connect a transactional email delivery provider before enabling these flows.
