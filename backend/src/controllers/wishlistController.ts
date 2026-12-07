
import { Request, Response } from "express";
import { ResultSetHeader } from "mysql2";
import db from "../config/database";
import { AuthRequest } from "../middleware/authMiddleware";

export const getWishlist = async (req: AuthRequest, res: Response) => {
  try {
    const [wishlist] = await db.execute(
      `SELECT wishlist.*, products.nama, products.harga, products.gambar
       FROM wishlist JOIN products ON wishlist.product_id = products.id
       WHERE wishlist.user_id = ?`,
      [req.user!.id]
    );

    res.json(wishlist);
  } catch (error) {
    res.status(500).json({ message: "Gagal mengambil wishlist", error });
  }
};

export const addWishlist = async (req: AuthRequest, res: Response) => {
  try {
    const { product_id } = req.body;

    await db.execute(
      "INSERT IGNORE INTO wishlist (user_id, product_id) VALUES (?, ?)",
      [req.user!.id, product_id]
    );

    res.status(201).json({ message: "Produk ditambahkan ke wishlist" });
  } catch (error) {
    res.status(500).json({ message: "Gagal menambahkan wishlist", error });
  }
};

export const deleteWishlist = async (req: AuthRequest, res: Response) => {
  try {
    const [result] = await db.execute<ResultSetHeader>(
      "DELETE FROM wishlist WHERE id = ? AND user_id = ?",
      [req.params.id, req.user!.id]
    );

    if (result.affectedRows === 0) {
      return res.status(404).json({ message: "Wishlist tidak ditemukan" });
    }

    res.json({ message: "Wishlist berhasil dihapus" });
  } catch (error) {
    res.status(500).json({ message: "Gagal menghapus wishlist", error });
  }
};
    