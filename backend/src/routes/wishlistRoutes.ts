import express from "express";
import {
  getWishlist,
  addWishlist,
  deleteWishlist
} from "../controllers/wishlistController";

import authMiddleware from "../middleware/authMiddleware";

const router = express.Router();

router.use(authMiddleware);

router.get("/", getWishlist);
router.post("/", addWishlist);
router.delete("/:id", deleteWishlist);

export default router;