
import { Response } from "express";
import { ResultSetHeader } from "mysql2";
import db from "../config/database";
import { AuthRequest } from "../middleware/authMiddleware";

export const getReviews = async (req: AuthRequest, res: Response) => {
  try {
    const [reviews] = await db.execute(
      `SELECT reviews.*, users.nama
       FROM reviews
       JOIN users ON reviews.user_id = users.id
       WHERE reviews.product_id = ?
       ORDER BY reviews.id DESC`,
      [req.params.productId]
    );

    res.json(reviews);
  } catch (error) {
    res.status(500).json({ message: "Gagal mengambil ulasan", error });
  }
};

export const createReview = async (req: AuthRequest, res: Response) => {
  try {
    const { product_id, rating, komentar } = req.body;

    if (!product_id || !rating || rating < 1 || rating > 5) {
      return res.status(400).json({ message: "Data ulasan tidak valid" });
    }

    const [existing]: any = await db.execute(
      "SELECT id FROM reviews WHERE user_id = ? AND product_id = ?",
      [req.user!.id, product_id]
    );

    if (existing.length > 0) {
      return res.status(400).json({ message: "Anda sudah memberi ulasan" });
    }

    await db.execute(
      `INSERT INTO reviews (user_id, product_id, rating, komentar)
       VALUES (?, ?, ?, ?)`,
      [req.user!.id, product_id, rating, komentar || null]
    );

    res.status(201).json({ message: "Ulasan berhasil ditambahkan" });
  } catch (error) {
    res.status(500).json({ message: "Gagal menambahkan ulasan", error });
  }
};

export const deleteReview = async (req: AuthRequest, res: Response) => {
  try {
    let query = "DELETE FROM reviews WHERE id = ?";
    const params: any[] = [req.params.id];

    if (req.user!.role !== "admin") {
      query += " AND user_id = ?";
      params.push(req.user!.id);
    }

    const [result] = await db.execute<ResultSetHeader>(query, params);

    if (result.affectedRows === 0) {
      return res.status(404).json({ message: "Ulasan tidak ditemukan" });
    }

    res.json({ message: "Ulasan berhasil dihapus" });
  } catch (error) {
    res.status(500).json({ message: "Gagal menghapus ulasan", error });
  }
};
