import { StrictMode } from 'react'
import { createRoot } from 'react-dom/client'
import './index.css'
import App from './App.tsx'
import { missingConfigKeys } from './config.ts'

createRoot(document.getElementById('root')!).render(
  <StrictMode>
    <App missingKeys={missingConfigKeys(import.meta.env)} />
  </StrictMode>,
)
