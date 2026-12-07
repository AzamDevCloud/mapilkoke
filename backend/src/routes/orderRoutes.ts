import express from "express";
import {
  getOrders,
  createOrder,
  getOrderById,
  updateOrderStatus
} from "../controllers/orderController";

import authMiddleware from "../middleware/authMiddleware";
import roleMiddleware from "../middleware/roleMiddleware";

const router = express.Router();  

router.use(authMiddleware); 

router.get("/", getOrders);
router.get("/:id", getOrderById);
router.post("/", createOrder);
router.put("/:id/status", roleMiddleware("admin"), updateOrderStatus);

export default router;