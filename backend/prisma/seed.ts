import 'dotenv/config';
import { PrismaClient, ProductCategory, SeatType } from '@prisma/client';
import * as bcrypt from 'bcryptjs';

const prisma = new PrismaClient();

// Fecha relativa a hoy, para que las funciones siempre sean futuras.
function at(daysFromNow: number, hour: number, minute = 0): Date {
  const d = new Date();
  d.setDate(d.getDate() + daysFromNow);
  d.setHours(hour, minute, 0, 0);
  return d;
}

async function main() {
  // ───────────── GÉNEROS ─────────────
  // upsert evita duplicar al ejecutar el seed varias veces.
  const genreNames = [
    'Drama',
    'Ciencia ficción',
    'Acción',
    'Animación',
    'Comedia',
    'Terror',
  ];

  for (const name of genreNames) {
    await prisma.genre.upsert({
      where: { name },
      update: {},
      create: { name },
    });
  }

  // ───────────── PELÍCULAS (ficticias, solo DEMO) ─────────────
  const movies = [
    {
      id: 101,
      title: 'La Última Función',
      synopsis:
        'El dueño de un cine de barrio decide proyectar una última película antes de cerrar para siempre.',
      durationMin: 108,
      rating: '+12',
      posterUrl: 'https://picsum.photos/seed/cinego-ultima-funcion/600/900',
      trailerUrl: null,
      releaseDate: new Date('2026-11-20T00:00:00-05:00'),
      featured: true,
      genres: ['Drama'],
    },
    {
      id: 102,
      title: 'Neón en la Lluvia',
      synopsis:
        'En una ciudad que nunca deja de llover, una detective persigue a un hacker que borra recuerdos.',
      durationMin: 124,
      rating: '+15',
      posterUrl: 'https://picsum.photos/seed/cinego-neon-lluvia/600/900',
      trailerUrl: null,
      releaseDate: new Date('2026-12-01T00:00:00-05:00'),
      featured: true,
      genres: ['Ciencia ficción', 'Acción'],
    },
    {
      id: 103,
      title: 'Mi Vecino el Dragón',
      synopsis:
        'Dos hermanos descubren que el nuevo vecino del edificio es un dragón con miedo a las alturas.',
      durationMin: 95,
      rating: 'TP',
      posterUrl: 'https://picsum.photos/seed/cinego-vecino-dragon/600/900',
      trailerUrl: null,
      releaseDate: new Date('2026-11-27T00:00:00-05:00'),
      featured: false,
      genres: ['Animación', 'Comedia'],
    },
    {
      id: 104,
      title: 'El Eco de la Casa Vieja',
      synopsis:
        'Una familia se muda a una casa donde cada noche se repite una conversación que nadie recuerda haber tenido.',
      durationMin: 102,
      rating: '+15',
      posterUrl: 'https://picsum.photos/seed/cinego-eco-casa/600/900',
      trailerUrl: null,
      releaseDate: new Date('2026-12-04T00:00:00-05:00'),
      featured: false,
      genres: ['Terror'],
    },
  ];

  for (const { genres, ...movie } of movies) {
    const genreRefs = genres.map((name) => ({ name }));
    await prisma.movie.upsert({
      where: { id: movie.id },
      update: { ...movie, genres: { set: genreRefs } },
      create: { ...movie, genres: { connect: genreRefs } },
    });
  }

  // ───────────── SALAS ─────────────
  const sala1 = await prisma.theater.upsert({
    where: { name: 'Sala 1' },
    update: {},
    create: { name: 'Sala 1' },
  });

  const salaVip = await prisma.theater.upsert({
    where: { name: 'Sala VIP' },
    update: {},
    create: { name: 'Sala VIP' },
  });

  // ───────────── SILLAS ─────────────
  // Sala 1: filas A-H con 10 sillas. Las dos primeras de la fila H son accesibles.
  const sala1Seats: {
    theaterId: number;
    row: string;
    number: number;
    type: SeatType;
  }[] = [];

  for (const row of ['A', 'B', 'C', 'D', 'E', 'F', 'G', 'H']) {
    for (let number = 1; number <= 10; number++) {
      sala1Seats.push({
        theaterId: sala1.id,
        row,
        number,
        type: row === 'H' && number <= 2 ? SeatType.ACCESSIBLE : SeatType.STANDARD,
      });
    }
  }

  // Sala VIP: filas A-D con 6 sillas.
  const vipSeats: typeof sala1Seats = [];
  for (const row of ['A', 'B', 'C', 'D']) {
    for (let number = 1; number <= 6; number++) {
      vipSeats.push({
        theaterId: salaVip.id,
        row,
        number,
        type: SeatType.VIP,
      });
    }
  }

  // skipDuplicates usa la restricción única (theaterId, row, number).
  await prisma.seat.createMany({
    data: [...sala1Seats, ...vipSeats],
    skipDuplicates: true,
  });

  // ───────────── FUNCIONES ─────────────
  // Ids fijos por ser datos DEMO. Las fechas son relativas a hoy.
  const showtimes = [
    { id: 201, movieId: 101, theaterId: sala1.id, startsAt: at(1, 15, 0), basePriceCop: 16000 },
    { id: 202, movieId: 101, theaterId: sala1.id, startsAt: at(1, 19, 30), basePriceCop: 18000 },
    { id: 203, movieId: 102, theaterId: sala1.id, startsAt: at(2, 18, 0), basePriceCop: 18000 },
    { id: 204, movieId: 102, theaterId: salaVip.id, startsAt: at(2, 21, 0), basePriceCop: 32000 },
    { id: 205, movieId: 103, theaterId: sala1.id, startsAt: at(1, 11, 0), basePriceCop: 14000 },
    { id: 206, movieId: 103, theaterId: sala1.id, startsAt: at(3, 14, 0), basePriceCop: 14000 },
    { id: 207, movieId: 104, theaterId: salaVip.id, startsAt: at(3, 20, 0), basePriceCop: 30000 },
    { id: 208, movieId: 104, theaterId: sala1.id, startsAt: at(3, 22, 0), basePriceCop: 18000 },
  ];

  for (const showtime of showtimes) {
    await prisma.showtime.upsert({
      where: { id: showtime.id },
      update: showtime,
      create: showtime,
    });
  }

  // ───────────── CONFITERÍA ─────────────
  const products = [
    {
      id: 301,
      name: 'Combo Clásico',
      description: 'Crispetas medianas + gaseosa mediana.',
      priceCop: 24000,
      imageUrl: 'https://picsum.photos/seed/cinego-combo-clasico/600/400',
      category: ProductCategory.COMBO,
    },
    {
      id: 302,
      name: 'Combo Pareja',
      description: 'Crispetas grandes + 2 gaseosas medianas.',
      priceCop: 38000,
      imageUrl: 'https://picsum.photos/seed/cinego-combo-pareja/600/400',
      category: ProductCategory.COMBO,
    },
    {
      id: 303,
      name: 'Crispetas grandes',
      description: 'Crispetas con mantequilla.',
      priceCop: 16000,
      imageUrl: 'https://picsum.photos/seed/cinego-crispetas/600/400',
      category: ProductCategory.SNACK,
    },
    {
      id: 304,
      name: 'Perro caliente',
      description: 'Salchicha, queso y salsas.',
      priceCop: 14000,
      imageUrl: 'https://picsum.photos/seed/cinego-perro/600/400',
      category: ProductCategory.SNACK,
    },
    {
      id: 305,
      name: 'Gaseosa mediana',
      description: null,
      priceCop: 9000,
      imageUrl: 'https://picsum.photos/seed/cinego-gaseosa/600/400',
      category: ProductCategory.DRINK,
    },
    {
      id: 306,
      name: 'Agua',
      description: null,
      priceCop: 5000,
      imageUrl: 'https://picsum.photos/seed/cinego-agua/600/400',
      category: ProductCategory.DRINK,
    },
  ];

  for (const product of products) {
    await prisma.product.upsert({
      where: { id: product.id },
      update: product,
      create: product,
    });
  }
  // Usuario de prueba (credenciales ficticias, van en el README)
  const passwordHash = await bcrypt.hash('Demo1234', 10);
  await prisma.user.upsert({
    where: { email: 'demo@cinego.com' },
    update: {},
    create: { name: 'Usuario Demo', email: 'demo@cinego.com', passwordHash },
  });
  console.log(
    `Datos de prueba CineGo: ${movies.length} películas, 2 salas, ` +
      `${sala1Seats.length + vipSeats.length} sillas, ${showtimes.length} funciones, ` +
      `${products.length} productos.`,
  );
}

main()
  .catch((error) => {
    console.error(error);
    process.exitCode = 1;
  })
  .finally(async () => {
    await prisma.$disconnect();
  });