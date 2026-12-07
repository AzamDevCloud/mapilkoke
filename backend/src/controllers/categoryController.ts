
import { Request, Response } from "express";
import type { ResultSetHeader, RowDataPacket } from "mysql2";
import db from "../config/database";
import {
  parseCategoryId,
  validateCategoryName
} from "../validations/categoryValidation";

const isDuplicateCategoryNameError = (error: unknown): boolean =>
  typeof error === "object" &&
  error !== null &&
  "code" in error &&
  error.code === "ER_DUP_ENTRY";

export const getCategories = async (req: Request, res: Response) => {
  try {
    const [categories] = await db.execute(
      "SELECT * FROM categories ORDER BY id DESC"
    );
    res.json(categories);
  } catch (error) {
    res.status(500).json({ message: "Gagal mengambil kategori", error });
  }
};

export const createCategory = async (req: Request, res: Response) => {
  try {
    const nama = validateCategoryName(req.body);

    if (nama === null) {
      return res.status(400).json({
        message: "Nama kategori wajib diisi dan harus berupa teks"
      });
    }

    const [existing] = await db.execute<RowDataPacket[]>(
      "SELECT id FROM categories WHERE nama = ?",
      [nama]
    );

    if (existing.length > 0) {
      return res.status(409).json({ message: "Nama kategori sudah digunakan" });
    }

    await db.execute("INSERT INTO categories (nama) VALUES (?)", [nama]);

    res.status(201).json({ message: "Kategori berhasil ditambahkan" });
  } catch (error) {
    if (isDuplicateCategoryNameError(error)) {
      return res.status(409).json({ message: "Nama kategori sudah digunakan" });
    }

    res.status(500).json({ message: "Gagal menambahkan kategori", error });
  }
};

export const updateCategory = async (req: Request, res: Response) => {
  try {
    const id = parseCategoryId(req.params.id);
    if (id === null) {
      return res.status(400).json({ message: "ID kategori tidak valid" });
    }

    const nama = validateCategoryName(req.body);
    if (nama === null) {
      return res.status(400).json({
        message: "Nama kategori wajib diisi dan harus berupa teks"
      });
    }

    const [existing] = await db.execute<RowDataPacket[]>(
      "SELECT id FROM categories WHERE nama = ? AND id <> ?",
      [nama, id]
    );

    if (existing.length > 0) {
      return res.status(409).json({ message: "Nama kategori sudah digunakan" });
    }

    const [result] = await db.execute<ResultSetHeader>(
      "UPDATE categories SET nama = ? WHERE id = ?",
      [nama, id]
    );

    if (result.affectedRows === 0) {
      return res.status(404).json({ message: "Kategori tidak ditemukan" });
    }

    res.json({ message: "Kategori berhasil diperbarui" });
  } catch (error) {
    if (isDuplicateCategoryNameError(error)) {
      return res.status(409).json({ message: "Nama kategori sudah digunakan" });
    }

    res.status(500).json({ message: "Gagal memperbarui kategori", error });
  }
};

export const deleteCategory = async (req: Request, res: Response) => {
  try {
    const id = parseCategoryId(req.params.id);
    if (id === null) {
      return res.status(400).json({ message: "ID kategori tidak valid" });
    }

    const [result] = await db.execute<ResultSetHeader>(
      "DELETE FROM categories WHERE id = ?",
      [id]
    );

    if (result.affectedRows === 0) {
      return res.status(404).json({ message: "Kategori tidak ditemukan" });
    }

    res.json({ message: "Kategori berhasil dihapus" });
  } catch (error) {
    res.status(500).json({ message: "Gagal menghapus kategori", error });
  }
};
