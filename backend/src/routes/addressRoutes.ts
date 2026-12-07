
import express from "express";
import {
  getAddresses,
  createAddress,
  updateAddress,
  deleteAddress
} from "../controllers/addressController";
import authMiddleware from "../middleware/authMiddleware";

const router = express.Router();

router.use(authMiddleware);

router.get("/", getAddresses);
router.post("/", createAddress);
router.put("/:id", updateAddress);
router.delete("/:id", deleteAddress);

export default router;
