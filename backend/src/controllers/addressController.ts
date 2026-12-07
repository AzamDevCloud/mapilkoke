
import { Response } from "express";
import { ResultSetHeader } from "mysql2";
import db from "../config/database";
import { AuthRequest } from "../middleware/authMiddleware";

export const getAddresses = async (req: AuthRequest, res: Response) => {
  try {
    const [addresses] = await db.execute(
      "SELECT * FROM addresses WHERE user_id = ?",
      [req.user!.id]
    );

    res.json(addresses);
  } catch (error) {
    res.status(500).json({ message: "Gagal mengambil alamat", error });
  }
};

export const createAddress = async (req: AuthRequest, res: Response) => {
  try {
    const { nama_penerima, telepon, alamat, kota, kode_pos } = req.body;

    if (!nama_penerima || !telepon || !alamat || !kota) {
      return res.status(400).json({ message: "Data alamat belum lengkap" });
    }

    await db.execute(
      `INSERT INTO addresses
       (user_id, nama_penerima, telepon, alamat, kota, kode_pos)
       VALUES (?, ?, ?, ?, ?, ?)`,
      [req.user!.id, nama_penerima, telepon, alamat, kota, kode_pos || null]
    );

    res.status(201).json({ message: "Alamat berhasil ditambahkan" });
  } catch (error) {
    res.status(500).json({ message: "Gagal menambahkan alamat", error });
  }
};

export const updateAddress = async (req: AuthRequest, res: Response) => {
  try {
    const { nama_penerima, telepon, alamat, kota, kode_pos } = req.body;

    const [result] = await db.execute<ResultSetHeader>(
      `UPDATE addresses SET nama_penerima = ?, telepon = ?,
       alamat = ?, kota = ?, kode_pos = ?
       WHERE id = ? AND user_id = ?`,
      [
        nama_penerima,
        telepon,
        alamat,
        kota,
        kode_pos || null,
        req.params.id,
        req.user!.id
      ]
    );

    if (result.affectedRows === 0) {
      return res.status(404).json({ message: "Alamat tidak ditemukan" });
    }

    res.json({ message: "Alamat berhasil diperbarui" });
  } catch (error) {
    res.status(500).json({ message: "Gagal memperbarui alamat", error });
  }
};

export const deleteAddress = async (req: AuthRequest, res: Response) => {
  try {
    const [result] = await db.execute<ResultSetHeader>(
      "DELETE FROM addresses WHERE id = ? AND user_id = ?",
      [req.params.id, req.user!.id]
    );

    if (result.affectedRows === 0) {
      return res.status(404).json({ message: "Alamat tidak ditemukan" });
    }

    res.json({ message: "Alamat berhasil dihapus" });
  } catch (error) {
    res.status(500).json({ message: "Gagal menghapus alamat", error });
  }
};
