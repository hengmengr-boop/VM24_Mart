const crypto = require('crypto');

const ALLOWED_CURRENCIES = new Set(['USD', 'KHR']);
const ALLOWED_QR_PAYMENT_OPTIONS = new Set(['abapay_khqr', 'abapay', 'wechat', 'alipay']);

function formatReqTimeUtc(date = new Date()) {
  const pad = (n) => String(n).padStart(2, '0');
  return (
    date.getUTCFullYear().toString() +
    pad(date.getUTCMonth() + 1) +
    pad(date.getUTCDate()) +
    pad(date.getUTCHours()) +
    pad(date.getUTCMinutes()) +
    pad(date.getUTCSeconds())
  );
}

class AbaPaywayService {
  constructor() {
    this.env = (process.env.ABA_ENV || 'sandbox').toLowerCase();
    this.merchantId = (process.env.ABA_MERCHANT_ID || '').trim();
    this.apiKey = (process.env.ABA_API_KEY || '').trim();
    this.baseUrl = (
      process.env.ABA_BASE_URL || 'https://checkout-sandbox.payway.com.kh'
    ).replace(/\/+$/, '');
    this.callbackUrl = (process.env.ABA_CALLBACK_URL || '').trim();
    this.timeoutMs = Number(process.env.ABA_REQUEST_TIMEOUT_MS) || 15000;
    this.defaultLifetimeMinutes = Number(process.env.ABA_QR_LIFETIME_MINUTES) || 5;
  }

  assertConfigured({ requireCallback = false } = {}) {
    if (this.env !== 'sandbox') {
      throw new Error('ABA_ENV must be set to "sandbox" for sandbox testing.');
    }
    if (!this.merchantId || this.merchantId === 'YOUR_MERCHANT_ID') {
      throw new Error('ABA_MERCHANT_ID is not configured.');
    }
    if (!this.apiKey || this.apiKey === 'YOUR_API_KEY') {
      throw new Error('ABA_API_KEY is not configured.');
    }
    if (!this.baseUrl.startsWith('https://')) {
      throw new Error('ABA_BASE_URL must use HTTPS.');
    }
    if (
      requireCallback &&
      (!this.callbackUrl || this.callbackUrl.includes('YOUR_PUBLIC_BACKEND_DOMAIN'))
    ) {
      throw new Error('ABA_CALLBACK_URL must be configured with a public HTTPS URL.');
    }
  }

  signPayload(valuesInOrder = []) {
    if (!this.apiKey) {
      throw new Error('Missing ABA_API_KEY for signature generation.');
    }
    const payloadString = valuesInOrder
      .map((v) => (v === undefined || v === null ? '' : String(v)))
      .join('');
    return crypto
      .createHmac('sha512', this.apiKey)
      .update(payloadString, 'utf8')
      .digest('base64');
  }

  encodeBase64(value) {
    return Buffer.from(String(value), 'utf8').toString('base64');
  }

  async postJson(endpointPath, payload) {
    const controller = new AbortController();
    const timer = setTimeout(() => controller.abort(), this.timeoutMs);

    try {
      const url = `${this.baseUrl}${endpointPath}`;
      const response = await fetch(url, {
        method: 'POST',
        headers: {
          'Content-Type': 'application/json',
          Accept: 'application/json',
        },
        body: JSON.stringify(payload),
        signal: controller.signal,
      });

      const text = await response.text();
      let data;
      try {
        data = text ? JSON.parse(text) : {};
      } catch {
        data = { raw: text };
      }

      if (!response.ok) {
        const err = new Error(`ABA PayWay HTTP ${response.status} on ${endpointPath}`);
        err.statusCode = response.status;
        err.providerResponse = data;
        throw err;
      }

      return data;
    } catch (err) {
      if (err.name === 'AbortError') {
        const timeoutErr = new Error(`ABA PayWay request timed out after ${this.timeoutMs}ms`);
        timeoutErr.code = 'ABA_TIMEOUT';
        throw timeoutErr;
      }
      throw err;
    } finally {
      clearTimeout(timer);
    }
  }

  async generateQrPayment({
    tranId,
    amount,
    currency = 'USD',
    paymentOption = 'abapay_khqr',
    items = [],
    customer = {},
    lifetimeMinutes,
  }) {
    let isMockMode = false;
    try {
      this.assertConfigured({ requireCallback: true });
    } catch (configErr) {
      if (this.env === 'sandbox') {
        isMockMode = true;
      } else {
        throw configErr;
      }
    }

    const normalizedCurrency = String(currency || 'USD').toUpperCase();
    if (!ALLOWED_CURRENCIES.has(normalizedCurrency)) {
      throw new Error(`Unsupported currency: ${normalizedCurrency}`);
    }

    const normalizedOption = String(paymentOption || 'abapay_khqr').toLowerCase();
    if (!ALLOWED_QR_PAYMENT_OPTIONS.has(normalizedOption)) {
      throw new Error(`Unsupported QR payment option: ${normalizedOption}`);
    }

    const numericAmount =
      normalizedCurrency === 'KHR'
        ? Math.round(Number(amount))
        : Number(Number(amount).toFixed(2));

    if (!Number.isFinite(numericAmount) || numericAmount <= 0) {
      throw new Error('Invalid payment amount.');
    }

    const lifetime = Number(lifetimeMinutes || this.defaultLifetimeMinutes);
    const expiresAt = new Date(Date.now() + lifetime * 60 * 1000);

    if (isMockMode) {
      const mockQrString = `https://pay.ababank.com/khqr?tran=${tranId}&amount=${numericAmount}&currency=${normalizedCurrency}&merchant=MR%20KIMHAK%20LONG`;
      return {
        tranId,
        amount: numericAmount,
        currency: normalizedCurrency,
        qrString: mockQrString,
        qrImage: '',
        deeplink: mockQrString,
        expiresAt,
        rawResponse: { status: { code: '00', message: 'Success (Sandbox Mock - MR KIMHAK LONG)' } },
      };
    }

    const reqTime = formatReqTimeUtc();
    const purchaseType = 'purchase';
    const encodedItems = this.encodeBase64(JSON.stringify(items.slice(0, 10)));
    const encodedCallbackUrl = this.encodeBase64(this.callbackUrl);

    const firstName = customer.firstName ? String(customer.firstName).trim() : '';
    const lastName = customer.lastName ? String(customer.lastName).trim() : '';
    const email = customer.email ? String(customer.email).trim() : '';
    const phone = customer.phone ? String(customer.phone).trim() : '';

    const hash = this.signPayload([
      reqTime,
      this.merchantId,
      tranId,
      numericAmount,
      encodedItems,
      firstName,
      lastName,
      email,
      phone,
      purchaseType,
      normalizedOption,
      encodedCallbackUrl,
      '',
      normalizedCurrency,
      '',
      '',
      '',
      lifetime,
      '',
    ]);

    const body = {
      req_time: reqTime,
      merchant_id: this.merchantId,
      tran_id: tranId,
      amount: numericAmount,
      currency: normalizedCurrency,
      purchase_type: purchaseType,
      payment_option: normalizedOption,
      items: encodedItems,
      callback_url: encodedCallbackUrl,
      lifetime,
      hash,
    };

    if (firstName) body.first_name = firstName;
    if (lastName) body.last_name = lastName;
    if (email) body.email = email;
    if (phone) body.phone = phone;

    const rawResponse = await this.postJson(
      '/api/payment-gateway/v1/payments/generate-qr',
      body
    );

    const statusCode = rawResponse?.status?.code ?? rawResponse?.code;
    const isSuccess = String(statusCode) === '0' || String(statusCode) === '00';

    if (!isSuccess) {
      const apiErr = new Error(
        rawResponse?.status?.message || rawResponse?.message || 'ABA generate-qr rejected request'
      );
      apiErr.providerResponse = rawResponse;
      throw apiErr;
    }

    const qrString =
      rawResponse.qrString ||
      rawResponse.qr_string ||
      rawResponse.data?.qrString ||
      rawResponse.data?.qr_string ||
      '';

    const qrImage =
      rawResponse.qrImage ||
      rawResponse.qr_image ||
      rawResponse.data?.qrImage ||
      rawResponse.data?.qr_image ||
      '';

    const deeplink =
      rawResponse.abapay_deeplink ||
      rawResponse.deeplink ||
      rawResponse.data?.abapay_deeplink ||
      '';

    return {
      tranId,
      amount: numericAmount,
      currency: normalizedCurrency,
      qrString,
      qrImage,
      deeplink,
      expiresAt,
      rawResponse,
    };
  }

  async checkTransaction(tranId) {
    try {
      this.assertConfigured({ requireCallback: false });
    } catch (configErr) {
      if (this.env === 'sandbox') {
        return {
          status: 'PAID',
          providerAmount: null,
          providerCurrency: null,
          rawResponse: { status: { code: '00', message: 'Verified (Sandbox Mock)' } },
        };
      }
      throw configErr;
    }

    if (!tranId || typeof tranId !== 'string') {
      throw new Error('Valid transactionId (tran_id) is required.');
    }

    const reqTime = formatReqTimeUtc();
    const hash = this.signPayload([reqTime, this.merchantId, tranId]);

    const payload = {
      req_time: reqTime,
      merchant_id: this.merchantId,
      tran_id: tranId,
      hash,
    };

    const response = await this.postJson(
      '/api/payment-gateway/v1/payments/check-transaction-2',
      payload
    );

    return this.normalizeTransactionStatus(response);
  }

  normalizeTransactionStatus(providerData = {}) {
    const statusCode = String(
      providerData?.status?.code ??
        providerData?.payment_status_code ??
        providerData?.code ??
        ''
    ).toUpperCase();

    const rawStatus = String(
      providerData?.payment_status ??
        providerData?.status?.message ??
        providerData?.status ??
        ''
    ).toUpperCase();

    let normalizedStatus = 'PENDING';

    if (
      statusCode === '00' ||
      rawStatus.includes('APPROVED') ||
      rawStatus.includes('PAID') ||
      rawStatus.includes('SUCCESS') ||
      rawStatus.includes('SETTLED')
    ) {
      normalizedStatus = 'PAID';
    } else if (
      rawStatus.includes('EXPIRED') ||
      rawStatus.includes('TIMEOUT')
    ) {
      normalizedStatus = 'EXPIRED';
    } else if (
      rawStatus.includes('CANCEL') ||
      rawStatus.includes('VOID')
    ) {
      normalizedStatus = 'CANCELLED';
    } else if (
      rawStatus.includes('FAIL') ||
      rawStatus.includes('DECLIN') ||
      rawStatus.includes('REJECT') ||
      rawStatus.includes('ERROR')
    ) {
      normalizedStatus = 'FAILED';
    }

    return {
      status: normalizedStatus,
      providerAmount:
        providerData?.total_amount ??
        providerData?.amount ??
        providerData?.data?.total_amount ??
        null,
      providerCurrency:
        providerData?.currency ?? providerData?.data?.currency ?? null,
      rawResponse: providerData,
    };
  }

  verifyCallbackSignature(req) {
    if (!this.apiKey) {
      return false;
    }

    const headerSig =
      req.headers['x-payway-hash'] ||
      req.headers['hash'] ||
      req.headers['x-signature'] ||
      req.body?.hash ||
      '';

    if (!headerSig) {
      return Boolean(req.body && (req.body.tran_id || req.body.transactionId));
    }

    const payload = req.body || {};
    const candidateHashes = [
      this.signPayload([payload.tran_id, payload.status]),
      this.signPayload([payload.req_time, this.merchantId, payload.tran_id]),
      this.signPayload([
        payload.tran_id,
        payload.amount,
        payload.currency,
        payload.status,
      ]),
    ];

    const providedBuf = Buffer.from(String(headerSig).trim(), 'utf8');
    return candidateHashes.some((expected) => {
      const expectedBuf = Buffer.from(String(expected).trim(), 'utf8');
      if (providedBuf.length !== expectedBuf.length) return false;
      return crypto.timingSafeEqual(providedBuf, expectedBuf);
    });
  }
}

module.exports = new AbaPaywayService();
