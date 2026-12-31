--!strict
-- Balde de fichas por jogador. Relógio injetado para poder ser testado.

export type Limiter = {
	rate: number,
	burst: number,
	buckets: { [any]: { tokens: number, last: number } },
}

local RateLimiter = {}

function RateLimiter.new(rate: number, burst: number): Limiter
	return { rate = rate, burst = burst, buckets = {} }
end

function RateLimiter.allow(limiter: Limiter, key: any, now: number): boolean
	local bucket = limiter.buckets[key]
	if not bucket then
		bucket = { tokens = limiter.burst, last = now }
		limiter.buckets[key] = bucket
	end
	bucket.tokens = math.min(limiter.burst, bucket.tokens + (now - bucket.last) * limiter.rate)
	bucket.last = now
	if bucket.tokens < 1 then
		return false
	end
	bucket.tokens -= 1
	return true
end

function RateLimiter.forget(limiter: Limiter, key: any)
	limiter.buckets[key] = nil
end

return RateLimiter
