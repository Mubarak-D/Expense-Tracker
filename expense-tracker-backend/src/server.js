require('dotenv').config();

const app = require('./app');
const assertEnv = require('./config/assertEnv');
const connectDB = require('./config/db');

const PORT = process.env.PORT || 5000;

const startServer = async () => {
  try {
    assertEnv();
    await connectDB();

    app.listen(PORT, () => {
      console.log(`ETML backend API listening on port ${PORT}`);
    });
  } catch (error) {
    console.error(`Failed to start server: ${error.message}`);
    process.exit(1);
  }
};

startServer();
