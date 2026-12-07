
import { Response, NextFunction } from "express";
import { AuthRequest } from "./authMiddleware";

const roleMiddleware = (role: string) => {
  return (req: AuthRequest, res: Response, next: NextFunction) => {
    if (req.user?.role !== role) {
      return res.status(403).json({
        message: "Akses ditolak"
      });
    }

    next();
  };
};

export default roleMiddleware;
