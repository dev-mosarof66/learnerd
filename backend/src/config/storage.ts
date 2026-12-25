import { GetObjectCommand, ListObjectsV2Command, NoSuchKey, PutObjectCommand, S3Client } from '@aws-sdk/client-s3';
import type { Readable } from 'node:stream';
import { env } from './env';

/**
 * Object storage (Neon Object Storage, or any S3-compatible store). Neon hands
 * out AWS-standard names, but keys may be saved under other S3-ish names, so
 * look for them like the SMS key. Only names are logged, never values.
 */
const find = (standard: string, pattern: RegExp) =>
  process.env[standard]
    ? standard
    : Object.keys(process.env).find((k) => /S3|STORAGE|BUCKET/i.test(k) && !/DATABASE|REDIS/i.test(k) && pattern.test(k) && process.env[k]);

const names = {
  accessKey: find('AWS_ACCESS_KEY_ID', /ACCESS_?KEY(_?ID)?$/i),
  secretKey: find('AWS_SECRET_ACCESS_KEY', /SECRET/i),
  endpoint: find('AWS_ENDPOINT_URL_S3', /(ENDPOINT|URL)$/i),
  region: find('AWS_REGION', /REGION$/i),
  bucket: find('STORAGE_BUCKET', /BUCKET/i),
};
const value = (name: string | undefined) => (name ? process.env[name]! : '');

const endpoint = value(names.endpoint);
/** The region signs requests; Neon endpoints name it, e.g. ...ap-southeast-1.aws.neon.tech. */
const region = value(names.region) || /([a-z]{2}-[a-z]+-\d)/.exec(endpoint)?.[1] || 'us-east-1';

export const storage = {
  /** Variable names in use, for the startup log. */
  names,
  enabled: Boolean(names.accessKey && names.secretKey && endpoint),
  bucket: env.STORAGE_BUCKET || value(names.bucket) || 'learnerd',
};

let client: S3Client | undefined;
function s3(): S3Client {
  client ??= new S3Client({
    endpoint,
    region,
    // Neon needs path-style addressing.
    forcePathStyle: true,
    credentials: { accessKeyId: value(names.accessKey), secretAccessKey: value(names.secretKey) },
  });
  return client;
}

export async function putObject(key: string, body: Buffer, contentType: string): Promise<void> {
  await s3().send(new PutObjectCommand({ Bucket: storage.bucket, Key: key, Body: body, ContentType: contentType }));
}

/** The whole object, or undefined when there is none. */
export async function getObjectBytes(key: string): Promise<Buffer | undefined> {
  try {
    const res = await s3().send(new GetObjectCommand({ Bucket: storage.bucket, Key: key }));
    return Buffer.from(await res.Body!.transformToByteArray());
  } catch (err) {
    if (err instanceof NoSuchKey || (err as { name?: string }).name === 'NoSuchKey') return undefined;
    throw err;
  }
}

export interface ObjectStream {
  body: Readable;
  contentType?: string;
  contentLength?: number;
  contentRange?: string;
  etag?: string;
}

/** A stream of the object (or of a byte range of it), or undefined when there is none. */
export async function getObjectStream(key: string, range?: string): Promise<ObjectStream | undefined> {
  try {
    const res = await s3().send(new GetObjectCommand({ Bucket: storage.bucket, Key: key, Range: range }));
    return {
      body: res.Body as Readable,
      contentType: res.ContentType,
      contentLength: res.ContentLength,
      contentRange: res.ContentRange,
      etag: res.ETag,
    };
  } catch (err) {
    if (err instanceof NoSuchKey || (err as { name?: string }).name === 'NoSuchKey') return undefined;
    throw err;
  }
}

/** Every key under a prefix. */
export async function listKeys(prefix: string): Promise<string[]> {
  const keys: string[] = [];
  let token: string | undefined;
  do {
    const res = await s3().send(new ListObjectsV2Command({ Bucket: storage.bucket, Prefix: prefix, ContinuationToken: token }));
    for (const o of res.Contents ?? []) if (o.Key) keys.push(o.Key);
    token = res.IsTruncated ? res.NextContinuationToken : undefined;
  } while (token);
  return keys;
}
