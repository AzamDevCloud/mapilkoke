
import { Request, Response } from "express";
import db from "../config/database";

export const getSalesReport = async (req: Request, res: Response) => {
  try {
    const [sales]: any = await db.execute(
      `SELECT COALESCE(SUM(total), 0) AS total_penjualan,
       COUNT(*) AS total_pesanan
       FROM orders WHERE status = 'selesai'`
    );

    const [monthly]: any = await db.execute(
      `SELECT MONTH(created_at) AS bulan,
       YEAR(created_at) AS tahun,
       SUM(total) AS penjualan,
       COUNT(*) AS jumlah_pesanan
       FROM orders
       WHERE status = 'selesai'
       GROUP BY YEAR(created_at), MONTH(created_at)
       ORDER BY tahun DESC, bulan DESC`
    );

    res.json({
      ringkasan: sales[0],  
      penjualanBulanan: monthly
    });
  } catch (error) {
    res.status(500).json({ message: "Gagal mengambil laporan", error });
  }
};
  