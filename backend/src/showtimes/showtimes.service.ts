import { Injectable, NotFoundException } from '@nestjs/common';
import { PrismaService } from '../prisma.service';

@Injectable()
export class ShowtimesService {
  constructor(private readonly prisma: PrismaService) {}

  /**
   * Libera las sillas de órdenes que no se pagaron a tiempo:
   * borra sus tickets (la silla vuelve a quedar libre) y marca la orden EXPIRED.
   * Se ejecuta cada vez que se consulta un mapa de sillas.
   */
  async releaseExpired() {
    const now = new Date();
    await this.prisma.$transaction([
      this.prisma.ticket.deleteMany({
        where: { order: { status: 'PENDING', expiresAt: { lt: now } } },
      }),
      this.prisma.order.updateMany({
        where: { status: 'PENDING', expiresAt: { lt: now } },
        data: { status: 'EXPIRED' },
      }),
    ]);
  }

  async findSeats(id: number) {
    await this.releaseExpired();

    const showtime = await this.prisma.showtime.findUnique({
      where: { id },
      include: {
        movie: { select: { id: true, title: true, posterUrl: true } },
        theater: {
          select: {
            id: true,
            name: true,
            seats: { orderBy: [{ row: 'asc' }, { number: 'asc' }] },
          },
        },
        // Un ticket = una silla ocupada (reservada, pagada o usada).
        tickets: { select: { seatId: true } },
      },
    });

    if (!showtime) {
      throw new NotFoundException(`La función ${id} no existe`);
    }

    const taken = new Set(showtime.tickets.map((t) => t.seatId));

    return {
      id: showtime.id,
      startsAt: showtime.startsAt,
      basePriceCop: showtime.basePriceCop,
      movie: showtime.movie,
      theater: { id: showtime.theater.id, name: showtime.theater.name },
      seats: showtime.theater.seats.map((seat) => ({
        id: seat.id,
        row: seat.row,
        number: seat.number,
        type: seat.type,
        status: taken.has(seat.id) ? 'TAKEN' : 'FREE',
      })),
    };
  }
}
