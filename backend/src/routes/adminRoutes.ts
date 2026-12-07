
import express from "express";
import {
  getDashboard,
  getCustomers
} from "../controllers/adminController";
import authMiddleware from "../middleware/authMiddleware";
import roleMiddleware from "../middleware/roleMiddleware";

const router = express.Router();

router.use(authMiddleware, roleMiddleware("admin"));

router.get("/dashboard", getDashboard);
router.get("/customers", getCustomers);

export default router;
