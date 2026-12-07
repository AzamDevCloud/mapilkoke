
import { Response } from "express";
import { ResultSetHeader } from "mysql2";
import db from "../config/database";
import { AuthRequest } from "../middleware/authMiddleware";

const orderStatusToDatabase = {
  pending: "pending",
  processing: "diproses",
  shipped: "dikirim",
  completed: "selesai",
  cancelled: "dibatalkan"
} as const;

type OrderStatus = keyof typeof orderStatusToDatabase;

const isOrderStatus = (status: unknown): status is OrderStatus =>
  typeof status === "string" &&
  Object.prototype.hasOwnProperty.call(orderStatusToDatabase, status);

const orderStatusSelect = `CASE status
  WHEN 'diproses' THEN 'processing'
  WHEN 'dikirim' THEN 'shipped'
  WHEN 'selesai' THEN 'completed'
  WHEN 'dibatalkan' THEN 'cancelled'
  ELSE status
END AS status`;

export const getOrders = async (req: AuthRequest, res: Response) => {
  try {
    let query = `SELECT id, user_id, address_id, total, ${orderStatusSelect}, created_at
      FROM orders`;
    let params: any[] = [];

    if (req.user!.role !== "admin") {
      query += " WHERE user_id = ?";
      params.push(req.user!.id);
    }

    query += " ORDER BY id DESC";

    const [orders] = await db.execute(query, params);
    res.json(orders);
  } catch (error) {
    res.status(500).json({ message: "Gagal mengambil pesanan", error });
  }
};

export const getOrderById = async (req: AuthRequest, res: Response) => {
  try {
    let query = `SELECT id, user_id, address_id, total, ${orderStatusSelect}, created_at
      FROM orders WHERE id = ?`;
    const params: any[] = [req.params.id];

    if (req.user!.role !== "admin") {
      query += " AND user_id = ?";
      params.push(req.user!.id);
    }

    const [orders]: any = await db.execute(query, params);

    if (orders.length === 0) {
      return res.status(404).json({ message: "Pesanan tidak ditemukan" });
    }

    const [items] = await db.execute(
      `SELECT order_items.*, products.nama, products.gambar
       FROM order_items
       JOIN products ON order_items.product_id = products.id
       WHERE order_items.order_id = ?`,
      [req.params.id]
    );

    res.json({ order: orders[0], items });
  } catch (error) {
    res.status(500).json({ message: "Gagal mengambil detail pesanan", error });
  }
};

export const createOrder = async (req: AuthRequest, res: Response) => {
  const connection = await db.getConnection();

  try {
    const { address_id } = req.body;

    await connection.beginTransaction();

    const [addresses]: any = await connection.execute(
      "SELECT id FROM addresses WHERE id = ? AND user_id = ?",
      [address_id, req.user!.id]
    );

    if (addresses.length === 0) {
      await connection.rollback();
      return res.status(400).json({ message: "Alamat tidak ditemukan" });
    }

    const [cart]: any = await connection.execute(
      `SELECT cart.product_id, cart.jumlah, products.harga, products.stok
       FROM cart JOIN products ON cart.product_id = products.id
       WHERE cart.user_id = ? FOR UPDATE`,
      [req.user!.id]
    );

    if (cart.length === 0) {
      await connection.rollback();
      return res.status(400).json({ message: "Keranjang masih kosong" });
    }

    let total = 0;

    for (const item of cart) {
      if (item.jumlah > item.stok) {
        await connection.rollback();
        return res.status(400).json({
          message: "Stok produk tidak mencukupi"
        });
      }

      total += Number(item.harga) * Number(item.jumlah);
    }

    const [order]: any = await connection.execute(
      `INSERT INTO orders (user_id, address_id, total, status)
       VALUES (?, ?, ?, 'pending')`,
      [req.user!.id, address_id, total]
    );

    for (const item of cart) {
      await connection.execute(
        `INSERT INTO order_items
         (order_id, product_id, jumlah, harga)
         VALUES (?, ?, ?, ?)`,
        [order.insertId, item.product_id, item.jumlah, item.harga]
      );

      await connection.execute(
        "UPDATE products SET stok = stok - ? WHERE id = ?",
        [item.jumlah, item.product_id]
      );
    }

    await connection.execute(
      "DELETE FROM cart WHERE user_id = ?",
      [req.user!.id]
    );

    await connection.commit();

    res.status(201).json({
      message: "Pesanan berhasil dibuat",
      order_id: order.insertId,
      total
    });
  } catch (error) {
    await connection.rollback();
    res.status(500).json({ message: "Gagal membuat pesanan", error });
  } finally {
    connection.release();
  }
};

export const updateOrderStatus = async (req: AuthRequest, res: Response) => {
  try {
    const { status } = req.body;

    if (!isOrderStatus(status)) {
      return res.status(400).json({ message: "Status pesanan tidak valid" });
    }

    const [result] = await db.execute<ResultSetHeader>(
      "UPDATE orders SET status = ? WHERE id = ?",
      [orderStatusToDatabase[status], req.params.id]
    );

    if (result.affectedRows === 0) {
      const [orders]: any = await db.execute(
        "SELECT id FROM orders WHERE id = ?",
        [req.params.id]
      );
      if (orders.length === 0) {
        return res.status(404).json({ message: "Pesanan tidak ditemukan" });
      }
    }

    res.json({ message: "Status pesanan berhasil diperbarui" });
  } catch (error) {
    res.status(500).json({ message: "Gagal memperbarui pesanan", error });
  }
};
