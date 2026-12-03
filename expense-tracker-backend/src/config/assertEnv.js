const PLACEHOLDER_SECRETS = ['replace_with_secure_secret', 'replace_me'];

const assertEnv = (env = process.env) => {
  if (!env.JWT_SECRET || PLACEHOLDER_SECRETS.includes(env.JWT_SECRET)) {
    throw new Error('JWT_SECRET must be set to your own random secret (see .env.example)');
  }
};

module.exports = assertEnv;
