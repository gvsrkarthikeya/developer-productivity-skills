require('dotenv').config();

const http = require('node:http');
const { handle } = require('./routes');

const port = process.env.PORT || 3000;

http.createServer(handle).listen(port, () => {
  console.log(`api listening on ${port}`);
});
