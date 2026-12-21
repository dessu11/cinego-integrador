import {
  BadRequestException,
  ConflictException,
  GoneException,
  HttpException,
  HttpStatus,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import { Prisma } from '@prisma/client';
import { randomUUID } from 'crypto';
import { PrismaService } from '../prisma.service';
import { ShowtimesService } from '../showtimes/showtimes.service';
import { CreateOrderDto } from './dto/create-order.dto';
import { PayOrderDto } from './dto/pay-order.dto';

const RESERVATION_MINUTES = 5;

const orderInclude = {
  tickets: {
    include: {
      seat: true,
      showtime: {
        include: {
          movie: { select: { id: true, title: true, posterUrl: true } },
          theater: { select: { id: true, name: true } },
        },
      },
    },
  },
  payment: true,
} satisfies Prisma.OrderInclude;

type OrderWithRelations = Prisma.OrderGetPayload<{
  include: typeof orderInclude;
}>;

@Injectable()
export class OrdersService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly showtimes: ShowtimesService,
  ) {}

  /**
   * Crea una orden PENDING y retiene las sillas durante 5 minutos.
   * Los tickets tienen un índice único (función, silla): si otra persona ya
   * tomó una de las sillas, la base de datos rechaza TODA la orden.
   */
  async create(userId: number, dto: CreateOrderDto) {
    await this.showtimes.releaseExpired();

    const showtime = await this.prisma.showtime.findUnique({
      where: { id: dto.showtimeId },
    });
    if (!showtime) {
      throw new NotFoundException(`La función ${dto.showtimeId} no existe`);
    }
    if (showtime.startsAt <= new Date()) {
      throw new BadRequestException('Esta función ya comenzó');
    }

    // Las sillas deben existir y pertenecer a la sala de la función.
    const seats = await this.prisma.seat.findMany({
      where: { id: { in: dto.seatIds }, theaterId: showtime.theaterId },
    });
    if (seats.length !== dto.seatIds.length) {
      throw new BadRequestException(
        'Alguna silla no pertenece a la sala de esta función',
      );
    }

    try {
      const order = await this.prisma.order.create({
        data: {
          userId,
          // El precio lo calcula el servidor, nunca viene del cliente.
          totalCop: showtime.basePriceCop * seats.length,
          expiresAt: new Date(Date.now() + RESERVATION_MINUTES * 60 * 1000),
          tickets: {
            create: seats.map((seat) => ({
              showtimeId: showtime.id,
              seatId: seat.id,
              priceCop: showtime.basePriceCop,
            })),
          },
        },
        include: orderInclude,
      });
      return this.toResponse(order);
    } catch (error) {
      // P2002 = violación del índice único: alguien más tomó la silla.
      if (
        error instanceof Prisma.PrismaClientKnownRequestError &&
        error.code === 'P2002'
      ) {
        throw new ConflictException(
          'Alguna de las sillas acaba de ser tomada. Elige otras.',
        );
      }
      throw error;
    }
  }

  /** Pago simulado: aprueba la orden y genera un QR único por ticket. */
  async pay(userId: number, orderId: number, dto: PayOrderDto) {
    await this.showtimes.releaseExpired();

    const order = await this.findOwned(userId, orderId);

    if (order.status === 'PAID') {
      throw new ConflictException('Esta orden ya fue pagada');
    }
    if (order.status !== 'PENDING') {
      throw new GoneException('La reserva venció. Elige tus sillas de nuevo.');
    }

    // Simulación: una tarjeta que termina en 0000 es rechazada.
    if (dto.method === 'CARD' && dto.cardNumber?.endsWith('0000')) {
      throw new HttpException(
        'Pago rechazado por el banco (simulación)',
        HttpStatus.PAYMENT_REQUIRED,
      );
    }

    // Todo o nada: pago, orden y tickets cambian en una sola transacción.
    await this.prisma.$transaction([
      this.prisma.payment.create({
        data: {
          orderId,
          method: dto.method,
          status: 'APPROVED',
          reference: `PAY-${randomUUID().slice(0, 8).toUpperCase()}`,
        },
      }),
      this.prisma.order.update({
        where: { id: orderId },
        data: { status: 'PAID' },
      }),
      ...order.tickets.map((ticket) =>
        this.prisma.ticket.update({
          where: { id: ticket.id },
          data: { status: 'VALID', qrCode: `CG-${randomUUID()}` },
        }),
      ),
    ]);

    return this.toResponse(await this.findOwned(userId, orderId));
  }

  /** Libera las sillas de una orden pendiente (el usuario se arrepintió). */
  async cancel(userId: number, orderId: number) {
    const order = await this.findOwned(userId, orderId);

    if (order.status === 'PENDING') {
      await this.prisma.$transaction([
        this.prisma.ticket.deleteMany({ where: { orderId } }),
        this.prisma.order.update({
          where: { id: orderId },
          data: { status: 'CANCELLED' },
        }),
      ]);
      return { id: orderId, status: 'CANCELLED' };
    }
    return { id: orderId, status: order.status };
  }

  /** Historial: solo las compras pagadas del usuario. */
  async findMine(userId: number) {
    const orders = await this.prisma.order.findMany({
      where: { userId, status: 'PAID' },
      orderBy: { createdAt: 'desc' },
      include: orderInclude,
    });
    return orders.map((order) => this.toResponse(order));
  }

  async findOne(userId: number, orderId: number) {
    return this.toResponse(await this.findOwned(userId, orderId));
  }

  // Solo devuelve órdenes del usuario autenticado.
  private async findOwned(userId: number, orderId: number) {
    const order = await this.prisma.order.findFirst({
      where: { id: orderId, userId },
      include: orderInclude,
    });
    if (!order) throw new NotFoundException('Orden no encontrada');
    return order;
  }

  private toResponse(order: OrderWithRelations) {
    const first = order.tickets[0];

    const tickets = [...order.tickets]
      .sort(
        (a, b) =>
          a.seat.row.localeCompare(b.seat.row) || a.seat.number - b.seat.number,
      )
      .map((ticket) => ({
        id: ticket.id,
        row: ticket.seat.row,
        number: ticket.seat.number,
        type: ticket.seat.type,
        priceCop: ticket.priceCop,
        status: ticket.status,
        qrCode: ticket.qrCode,
      }));

    return {
      id: order.id,
      status: order.status,
      totalCop: order.totalCop,
      expiresAt: order.expiresAt,
      createdAt: order.createdAt,
      showtime: first
        ? {
            id: first.showtime.id,
            startsAt: first.showtime.startsAt,
            movieTitle: first.showtime.movie.title,
            posterUrl: first.showtime.movie.posterUrl,
            theaterName: first.showtime.theater.name,
          }
        : null,
      tickets,
      payment: order.payment
        ? {
            method: order.payment.method,
            status: order.payment.status,
            reference: order.payment.reference,
          }
        : null,
    };
  }
}
