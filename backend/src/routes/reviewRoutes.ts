
import express from "express";
import {
  getReviews,
  createReview,
  deleteReview
} from "../controllers/reviewController";
import authMiddleware from "../middleware/authMiddleware";

const router = express.Router();

router.get("/product/:productId", getReviews);
router.post("/", authMiddleware, createReview);
router.delete("/:id", authMiddleware, deleteReview);

export default router;
