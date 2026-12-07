
import { Response } from "express";
import { ResultSetHeader } from "mysql2";
import db from "../config/database";
import { AuthRequest } from "../middleware/authMiddleware";

export const getCart = async (req: AuthRequest, res: Response) => {
  try {
    const [cart] = await db.execute(
      `SELECT cart.*, products.nama, products.harga, products.gambar
       FROM cart JOIN products ON cart.product_id = products.id
       WHERE cart.user_id = ?`,
      [req.user!.id]
    );

    res.json(cart);
  } catch (error) {
    res.status(500).json({ message: "Gagal mengambil keranjang", error });
  }
};

export const addToCart = async (req: AuthRequest, res: Response) => {
  try {
    const { product_id, jumlah } = req.body;

    if (!product_id || !jumlah || jumlah < 1) {
      return res.status(400).json({ message: "Data keranjang tidak valid" });
    }

    const [products]: any = await db.execute(
      "SELECT stok FROM products WHERE id = ?",
      [product_id]
    );

    if (products.length === 0 || products[0].stok < jumlah) {
      return res.status(400).json({ message: "Stok produk tidak mencukupi" });
    }

    await db.execute(
      `INSERT INTO cart (user_id, product_id, jumlah)
       VALUES (?, ?, ?)
       ON DUPLICATE KEY UPDATE jumlah = jumlah + VALUES(jumlah)`,
      [req.user!.id, product_id, jumlah]
    );

    res.status(201).json({ message: "Produk masuk keranjang" });
  } catch (error) {
    res.status(500).json({ message: "Gagal menambahkan keranjang", error });
  }
};

export const updateCart = async (req: AuthRequest, res: Response) => {
  try {
    const { jumlah } = req.body;

    if (!jumlah || jumlah < 1) {
      return res.status(400).json({ message: "Jumlah tidak valid" });
    }

    const [result] = await db.execute<ResultSetHeader>(
      "UPDATE cart SET jumlah = ? WHERE id = ? AND user_id = ?",
      [jumlah, req.params.id, req.user!.id]
    );

    if (result.affectedRows === 0) {
      return res.status(404).json({ message: "Item keranjang tidak ditemukan" });
    }

    res.json({ message: "Keranjang berhasil diperbarui" });
  } catch (error) {
    res.status(500).json({ message: "Gagal memperbarui keranjang", error });
  }
};

export const deleteCart = async (req: AuthRequest, res: Response) => {
  try {
    const [result] = await db.execute<ResultSetHeader>(
      "DELETE FROM cart WHERE id = ? AND user_id = ?",
      [req.params.id, req.user!.id]
    );

    if (result.affectedRows === 0) {
      return res.status(404).json({ message: "Item keranjang tidak ditemukan" });
    }

    res.json({ message: "Item berhasil dihapus dari keranjang" });
  } catch (error) {
    res.status(500).json({ message: "Gagal menghapus keranjang", error });
  }
};
