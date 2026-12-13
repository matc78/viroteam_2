/**
 * Point d'entrée Stripe : réexports des callables et du webhook Stripe.
 *
 * Les implémentations vivent dans ./stripe/ :
 * - client.ts : secrets, sélection test/live, client API, mapping d'erreurs ;
 * - connect.ts : onboarding Connect (Accounts v2) et statut ;
 * - checkout.ts : PaymentIntent de cotisation (destination charge) ;
 * - webhooks.ts : webhook Stripe (source de vérité des paiements CB).
 *
 * `index.ts` et les tests se réfèrent à ce fichier : ne pas supprimer.
 */

export {
  createStripeConnectLink,
  createStripeConnectLinkDev,
  getStripeConnectStatus,
  getStripeConnectStatusDev,
} from "./stripe/connect";

export {
  createStripeCheckout,
  createStripeCheckoutDev,
} from "./stripe/checkout";

export {
  stripeWebhook,
  stripeWebhookDev,
} from "./stripe/webhooks";
