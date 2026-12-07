
import express from "express";
import { getSalesReport } from "../controllers/reportController";
import authMiddleware from "../middleware/authMiddleware";
import roleMiddleware from "../middleware/roleMiddleware";

const router = express.Router();

router.use(authMiddleware, roleMiddleware("admin"));

router.get("/sales", getSalesReport);

export default router;
