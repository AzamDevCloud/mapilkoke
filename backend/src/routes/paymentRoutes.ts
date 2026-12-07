
import express from "express";
import {
  getPayments,
  createPayment,
  updatePayment
} from "../controllers/paymentController";
import authMiddleware from "../middleware/authMiddleware";
import roleMiddleware from "../middleware/roleMiddleware";

const router = express.Router();

router.use(authMiddleware);

router.get("/", getPayments);
router.post("/", createPayment);
router.put("/:id", roleMiddleware("admin"), updatePayment);

export default router;
