const mongoose = require('mongoose');

async function connectDB() {
  const uri = process.env.MONGODB_URI || 'mongodb://localhost:27017/visualli';

  try {
    await mongoose.connect(uri);
    // Log the host only: the full URI can contain a password.
    console.log(`MongoDB connected: ${mongoose.connection.host}`);
  } catch (err) {
    console.error('MongoDB connection error:', err.message);
    process.exit(1); // fail fast — no point running a server with no DB
  }
}

module.exports = connectDB;