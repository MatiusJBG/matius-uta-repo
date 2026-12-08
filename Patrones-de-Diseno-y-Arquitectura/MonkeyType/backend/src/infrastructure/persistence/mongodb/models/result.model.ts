import mongoose, { Schema } from "mongoose";

const resultSchema = new Schema({
    userId: {
        type: Schema.Types.ObjectId,
        ref: 'User',
        required: true,
    },
    wpm: {
        type: Number,
        required: true,
    },
    accuracy: {
        type: Number,
        required: true,
    },
    time: {
        type: Number,
        required: true,
    },
    words: {
        type: Number,
        required: true,
    },
    errorCount: {
        type: Number,
        default: 0,
    },
    createdAt: {
        type: Date,
        default: Date.now,
    }
});

export const ResultModel = mongoose.model("Result", resultSchema);
