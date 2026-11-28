import { eq } from 'drizzle-orm'
import { type NextRequest, NextResponse } from 'next/server'

import { db } from '@/db'
import { tag as tagTable } from '@/db/schema'
import { hashTagSecret, isTagSecret } from '@/lib/tag-secret'

// The secret is in the path, so keep it out of referrers and caches.
const PRIVATE = { 'Referrer-Policy': 'no-referrer', 'Cache-Control': 'no-store' }

// TODO understand type
export async function GET(request: NextRequest, { params }: { params: Promise<{ secret: string }> }) {
  const { secret } = await params

  if (!isTagSecret(secret)) return notFound()

  const tag = await db.query.tag.findFirst({
    columns: { id: true },
    where: eq(tagTable.secretHash, hashTagSecret(secret)),
  })
  if (!tag) return notFound()

  // TODO redirect to linked spot (if any)
  // TODO understand request.url safety
  return NextResponse.redirect(new URL('/spots/new', request.url), { status: 303, headers: PRIVATE })
}

function notFound() {
  return new NextResponse('Not found', { status: 404, headers: PRIVATE })
}
