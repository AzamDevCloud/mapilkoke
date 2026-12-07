
import { Request, Response } from "express";
import db from "../config/database";

export const getDashboard = async (req: Request, res: Response) => {
  try {
    const [products]: any = await db.execute(
      "SELECT COUNT(*) AS total FROM products"
    );

    const [customers]: any = await db.execute(
      "SELECT COUNT(*) AS total FROM users WHERE role = 'buyer'"
    );

    const [orders]: any = await db.execute(
      "SELECT COUNT(*) AS total FROM orders"
    );

    const [sales]: any = await db.execute(
      `SELECT COALESCE(SUM(total), 0) AS total
       FROM orders WHERE status = 'selesai'`
    );

    res.json({
      totalProduk: products[0].total,
      totalPelanggan: customers[0].total,
      totalPesanan: orders[0].total,
      totalPenjualan: sales[0].total
    });
  } catch (error) {
    res.status(500).json({ message: "Gagal mengambil dashboard", error });
  }
};

export const getCustomers = async (req: Request, res: Response) => {
  try {
    const [customers] = await db.execute(
      `SELECT id, nama, email, role
       FROM users WHERE role = 'buyer'
       ORDER BY id DESC`
    );

    res.json(customers);
  } catch (error) {
    res.status(500).json({ message: "Gagal mengambil pelanggan", error });
  }
};
