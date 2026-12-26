import { cleanup, render, screen } from '@testing-library/react'
import { afterEach, expect, test } from 'vitest'
import App from './App.tsx'
import { missingConfigKeys } from './config.ts'

afterEach(cleanup)

test('shows the title right-to-left', () => {
  render(<App missingKeys={[]} />)

  expect(screen.getByRole('main').getAttribute('dir')).toBe('rtl')
  expect(screen.getByRole('heading').textContent).toBe('إدارة بيتك تمام')
  expect(screen.queryByRole('alert')).toBeNull()
})

test('names the missing configuration values', () => {
  const env = { ...import.meta.env, VITE_SUPABASE_URL: 'https://example.supabase.co' }
  delete env.VITE_SUPABASE_PUBLISHABLE_KEY

  render(<App missingKeys={missingConfigKeys(env)} />)

  const message = screen.getByRole('alert').textContent
  expect(message).toContain('VITE_SUPABASE_PUBLISHABLE_KEY')
  expect(message).not.toContain('VITE_SUPABASE_URL')
})
