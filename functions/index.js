const { onCall, HttpsError } = require("firebase-functions/v2/https");
const { defineSecret } = require("firebase-functions/params");
const Stripe = require("stripe");
const https = require("https");

const stripeSecret = defineSecret("STRIPE_SECRET");

exports.createPaymentIntent = onCall(
  { secrets: [stripeSecret] },
  async (request) => {
    try {
      const secretValue = stripeSecret.value().trim();
      console.log("Secret loaded, length:", secretValue ? secretValue.length : 0);

      // Test basic connectivity to Stripe
      await new Promise((resolve) => {
        https.get("https://api.stripe.com", (res) => {
          console.log("Stripe reachable, HTTP status:", res.statusCode);
          resolve();
        }).on("error", (err) => {
          console.log("Stripe connectivity test FAILED:", err.message, err.code);
          resolve();
        });
      });

      const stripe = new Stripe(secretValue);

      const amount = parseFloat(request.data.amount);
      const currency = request.data.currency || "sgd";
      const idempotencyKey = request.data.idempotencyKey;

      console.log("Creating PaymentIntent:", { amount, currency, idempotencyKey });

      if (isNaN(amount) || amount <= 0) {
        throw new HttpsError("invalid-argument", "Invalid amount");
      }

      const paymentIntent = await stripe.paymentIntents.create({
        amount: Math.round(amount * 100),
        currency: currency,
        payment_method_types: ["card"],
      });

      console.log("PaymentIntent created:", paymentIntent.id);
      return { clientSecret: paymentIntent.client_secret };
    } catch (e) {
      console.error("Error in createPaymentIntent:", e.message, e.type);
      if (e instanceof HttpsError) throw e;
      throw new HttpsError("internal", e.message);
    }
  }
);
