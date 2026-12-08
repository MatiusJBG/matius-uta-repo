import mongoose, { Schema} from "mongoose";
import { UserRole } from "../../../../domain";

const userSchema = new Schema({
    name: { 
      type: String, 
      required: [true, 'Name is required'],
    },
    email: {
      type: String,
      required: [true, 'Email is required'],
      unique: true
    },
    password: { 
      type: String,
      required: [true, 'Password is required'] 
    },
    imageUrl: {
      type: String,
    },
    roles: {
      type: [String],
      default: [UserRole.User],
      enum: Object.values(UserRole),
    }
});

export const UserModel = mongoose.model("User", userSchema);
