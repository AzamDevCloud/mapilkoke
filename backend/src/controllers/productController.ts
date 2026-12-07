
import { Request, Response } from "express";
import type {} from "multer";
import { ResultSetHeader } from "mysql2";
import db from "../config/database";
import cloudinary from "../config/cloudinary";

const uploadImage = (file: Express.Multer.File): Promise<string> => {
  return new Promise((resolve, reject) => {
    cloudinary.uploader.upload_stream(
      { folder: "toydistrict" },
      (error, result) => {
        if (error || !result) return reject(error);
        resolve(result.secure_url);
      }
    ).end(file.buffer);
  });
};

export const getProducts = async (req: Request, res: Response) => {
  try {
    const [products] = await db.execute(
      "SELECT * FROM products ORDER BY id DESC"
    );
    res.json(products);
  } catch (error) {
    res.status(500).json({ message: "Gagal mengambil produk", error });
  }
};

export const getProductById = async (req: Request, res: Response) => {
  try {
    const [products]: any = await db.execute(
      "SELECT * FROM products WHERE id = ?",
      [req.params.id]
    );

    if (products.length === 0) {
      return res.status(404).json({ message: "Produk tidak ditemukan" });
    }

    res.json(products[0]);
  } catch (error) {
    res.status(500).json({ message: "Gagal mengambil produk", error });
  }
};

export const createProduct = async (req: Request, res: Response) => {
  try {
    const { nama, category_id, harga, stok, deskripsi } = req.body;

    if (!nama || !category_id || harga == null || stok == null) {
      return res.status(400).json({ message: "Data produk belum lengkap" });
    }

    const gambar = req.file ? await uploadImage(req.file) : null;

    const [result] = await db.execute<ResultSetHeader>(
      `INSERT INTO products
      (nama, category_id, harga, stok, deskripsi, gambar)
      VALUES (?, ?, ?, ?, ?, ?)`,
      [nama, category_id, harga, stok, deskripsi || null, gambar]
    );

    res.status(201).json({
      message: "Produk berhasil ditambahkan",
      id: result.insertId
    });
  } catch (error) {
    res.status(500).json({ message: "Gagal menambahkan produk", error });
  }
};

export const updateProduct = async (req: Request, res: Response) => {
  try {
    const { nama, category_id, harga, stok, deskripsi } = req.body;

    const [products]: any = await db.execute(
      "SELECT gambar FROM products WHERE id = ?",
      [req.params.id]
    );

    if (products.length === 0) {
      return res.status(404).json({ message: "Produk tidak ditemukan" });
    }

    const gambar = req.file
      ? await uploadImage(req.file)
      : products[0].gambar;

    await db.execute(
      `UPDATE products SET nama = ?, category_id = ?,
      harga = ?, stok = ?, deskripsi = ?, gambar = ?
      WHERE id = ?`,
      [nama, category_id, harga, stok, deskripsi, gambar, req.params.id]
    );

    res.json({ message: "Produk berhasil diperbarui" });
  } catch (error) {
    res.status(500).json({ message: "Gagal memperbarui produk", error });
  }
};

export const deleteProduct = async (req: Request, res: Response) => {
  try {
    const [result] = await db.execute<ResultSetHeader>(
      "DELETE FROM products WHERE id = ?",
      [req.params.id]
    );

    if (result.affectedRows === 0) {
      return res.status(404).json({ message: "Produk tidak ditemukan" });
    }

    res.json({ message: "Produk berhasil dihapus" });
  } catch (error) {
    res.status(500).json({ message: "Gagal menghapus produk", error });
  }
};
