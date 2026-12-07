
import { Response } from "express";
import { ResultSetHeader } from "mysql2";
import db from "../config/database";
import { AuthRequest } from "../middleware/authMiddleware";

const paymentStatusToDatabase = {
  pending: "pending",
  paid: "berhasil",
  failed: "gagal"
} as const;

type PaymentStatus = keyof typeof paymentStatusToDatabase;

const isPaymentStatus = (status: unknown): status is PaymentStatus =>
  typeof status === "string" &&
  Object.prototype.hasOwnProperty.call(paymentStatusToDatabase, status);

const paymentStatusSelect = `CASE status
  WHEN 'berhasil' THEN 'paid'
  WHEN 'gagal' THEN 'failed'
  ELSE 'pending'
END AS status`;

export const getPayments = async (req: AuthRequest, res: Response) => {
  try {
    let query = `SELECT id, user_id, order_id, jumlah, metode,
      ${paymentStatusSelect}, created_at
      FROM payments`;
    const params: any[] = [];

    if (req.user!.role !== "admin") {
      query += " WHERE user_id = ?";
      params.push(req.user!.id);
    }

    query += " ORDER BY id DESC";

    const [payments] = await db.execute(query, params);

    res.json(payments);
  } catch (error) {
    res.status(500).json({ message: "Gagal mengambil pembayaran", error });
  }
};

export const createPayment = async (req: AuthRequest, res: Response) => {
  try {
    const { order_id, metode } = req.body;

    if (!order_id || !["transfer", "qris", "cod"].includes(metode)) {
      return res.status(400).json({ message: "Data pembayaran tidak valid" });
    }

    const [orders]: any = await db.execute(
      "SELECT id, total FROM orders WHERE id = ? AND user_id = ?",
      [order_id, req.user!.id]
    );

    if (orders.length === 0) {
      return res.status(404).json({ message: "Pesanan tidak ditemukan" });
    }

    const [existing]: any = await db.execute(
      "SELECT id FROM payments WHERE order_id = ?",
      [order_id]
    );

    if (existing.length > 0) {
      return res.status(400).json({ message: "Pembayaran sudah dibuat" });
    }

    await db.execute(
      `INSERT INTO payments (user_id, order_id, jumlah, metode, status)
       VALUES (?, ?, ?, ?, 'pending')`,
      [req.user!.id, order_id, orders[0].total, metode]
    );

    res.status(201).json({ message: "Pembayaran berhasil dibuat" });
  } catch (error) {
    res.status(500).json({ message: "Gagal membuat pembayaran", error });
  }
};

export const updatePayment = async (req: AuthRequest, res: Response) => {
  const connection = await db.getConnection();

  try {
    const { status } = req.body;

    if (!isPaymentStatus(status)) {
      return res.status(400).json({ message: "Status pembayaran tidak valid" });
    }

    await connection.beginTransaction();

    const [payments]: any = await connection.execute(
      "SELECT id, order_id FROM payments WHERE id = ?",
      [req.params.id]
    );

    if (payments.length === 0) {
      await connection.rollback();
      return res.status(404).json({ message: "Pembayaran tidak ditemukan" });
    }

    const [result] = await connection.execute<ResultSetHeader>(
      "UPDATE payments SET status = ? WHERE id = ?",
      [paymentStatusToDatabase[status], req.params.id]
    );

    if (result.affectedRows === 0) {
      await connection.rollback();
      return res.status(404).json({ message: "Pembayaran tidak ditemukan" });
    }

    if (status === "paid") {
      await connection.execute(
        "UPDATE orders SET status = 'diproses' WHERE id = ?",
        [payments[0].order_id]
      );
    }

    await connection.commit();
    res.json({ message: "Status pembayaran berhasil diperbarui" });
  } catch (error) {
    await connection.rollback();
    res.status(500).json({ message: "Gagal memperbarui pembayaran", error });
  } finally {
    connection.release();
  }
};
