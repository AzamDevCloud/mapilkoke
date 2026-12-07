import express from "express";
import {
  getCart,
  addToCart,
  updateCart,
  deleteCart
} from "../controllers/cartController";

import authMiddleware from "../middleware/authMiddleware";

const router = express.Router();

router.use(authMiddleware);

router.get("/", getCart);
router.post("/", addToCart);
router.put("/:id", updateCart);
router.delete("/:id", deleteCart);

export default router;