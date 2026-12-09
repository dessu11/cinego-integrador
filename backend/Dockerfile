FROM node:22-slim

# Prisma necesita openssl
RUN apt-get update -y && apt-get install -y openssl && rm -rf /var/lib/apt/lists/*

WORKDIR /app

COPY package*.json ./
RUN npm ci

COPY . .

# Genera el cliente de Prisma y compila Nest
RUN DATABASE_URL="postgresql://user:pass@localhost:5432/db" npx prisma generate
RUN npm run build

EXPOSE 3000

# Aplica las migraciones y arranca la API
CMD ["sh", "-c", "npx prisma migrate deploy && node dist/main"]