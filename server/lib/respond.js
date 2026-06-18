// Shared HTTP plumbing for the API handlers: method guard + error mapping.

// Turns a thrown error into the right status. Errors we raise on purpose carry
// a `.status` (400 invalid input, 401 unauthenticated); anything else is an
// unexpected 500 and gets logged.
function sendError(res, err) {
  const status = err.status || 500;
  if (status === 500) console.error(err);
  res.status(status).json({error: {message: err.message || "Server error."}});
}

// Rejects anything but the expected method. Returns true if handled (caller
// should stop), false to continue.
function rejectNonPost(req, res) {
  if (req.method === "POST") return false;
  res.setHeader("Allow", "POST");
  res.status(405).json({error: {message: "Method not allowed."}});
  return true;
}

module.exports = {sendError, rejectNonPost};
