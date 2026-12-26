type AppProps = {
  missingKeys: string[]
}

export default function App({ missingKeys }: AppProps) {
  return (
    <main dir="rtl">
      <h1>إدارة بيتك تمام</h1>
      {missingKeys.length > 0 && (
        <p role="alert">
          إعدادات اللوحة ناقصة: <bdi>{missingKeys.join(', ')}</bdi>
        </p>
      )}
    </main>
  )
}
