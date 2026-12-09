import { Injectable, NotFoundException } from '@nestjs/common';
import { PrismaService } from '../prisma.service';

@Injectable()
export class MoviesService {
  constructor(private readonly prisma: PrismaService) {}

  async findAll(genreId?: number, featured?: boolean) {
    const now = new Date();

    return this.prisma.movie.findMany({
      where: {
        active: true,
        // equivale al "startsAt >= ahora": solo películas con funciones por venir
        showtimes: { some: { startsAt: { gte: now } } },
        ...(genreId !== undefined ? { genres: { some: { id: genreId } } } : {}),
        ...(featured !== undefined ? { featured } : {}),
      },
      include: {
        genres: { select: { id: true, name: true } },
        showtimes: {
          where: { startsAt: { gte: now } },
          orderBy: { startsAt: 'asc' },
          select: {
            id: true,
            startsAt: true,
            basePriceCop: true,
            theater: { select: { id: true, name: true } },
          },
        },
      },
      orderBy: [{ featured: 'desc' }, { releaseDate: 'desc' }],
    });
  }

  async findOne(id: number) {
    const movie = await this.prisma.movie.findUnique({
      where: { id },
      include: {
        genres: { select: { id: true, name: true } },
        showtimes: {
          where: { startsAt: { gte: new Date() } },
          orderBy: { startsAt: 'asc' },
          select: {
            id: true,
            startsAt: true,
            basePriceCop: true,
            theater: { select: { id: true, name: true } },
          },
        },
      },
    });

    if (!movie) {
      throw new NotFoundException(`La película ${id} no existe`);
    }
    return movie;
  }
}