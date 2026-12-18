"use client";
import { useEffect, useState } from "react";
import {
  QueryClient,
  QueryClientProvider,
  useQuery,
} from "@tanstack/react-query";
import { useForm } from "react-hook-form";
import { z } from "zod";
import { api, User } from "./model";
import Workspace from "./workspace";
function Login({ refresh }: { refresh: () => void }) {
  const [show, setShow] = useState(false),
    [error, setError] = useState("");
  const {
    register,
    handleSubmit,
    formState: { isSubmitting },
  } = useForm<{ email: string; password: string; remember: boolean }>();
  return (
    <main className="login">
      <form
        onSubmit={handleSubmit(async (v) => {
          setError("");
          if (!z.email().safeParse(v.email).success)
            return setError("Enter a valid email address.");
          try {
            await api("/auth/login", "POST", v);
            refresh();
          } catch (e) {
            setError((e as Error).message);
          }
        })}
      >
        <img width="163" height="68" src="/brand.svg" alt="Nabta · نبتة" />
        <h1>Welcome Back</h1>
        <label className="entry">
          <img alt="" src="/email.svg" />
          <input
            required
            type="email"
            aria-label="Email"
            placeholder="Email"
            autoComplete="username"
            {...register("email")}
          />
        </label>
        <label className="entry">
          <img alt="" src="/lock.svg" />
          <input
            required
            type={show ? "text" : "password"}
            aria-label="Password"
            placeholder="Password"
            autoComplete="current-password"
            {...register("password")}
          />
          <button
            type="button"
            aria-label={show ? "Hide password" : "Show password"}
            aria-pressed={show}
            onClick={() => setShow(!show)}
          >
            <img alt="" src="/eye.svg" />
          </button>
        </label>
        <label className="remember">
          <input type="checkbox" {...register("remember")} />
          Remember me
        </label>
        {error && <small role="alert">{error}</small>}
        <button className="primary" disabled={isSubmitting}>
          {isSubmitting ? "Signing in…" : "Log In"}
        </button>
      </form>
    </main>
  );
}
function Session() {
  const { data, error, refetch, isPending } = useQuery({
    queryKey: ["me"],
    queryFn: () => api<User>("/auth/me"),
  });
  useEffect(() => {
    const fn = () => location.reload();
    window.addEventListener("expired", fn);
    return () => window.removeEventListener("expired", fn);
  }, []);
  if (isPending) return <div className="center">Opening Nabta…</div>;
  if (
    error?.message === "Sign in to continue." ||
    error?.message === "Session ended."
  )
    return <Login refresh={refetch} />;
  if (error || !data)
    return (
      <div className="center">
        {error?.message}
        <button onClick={() => refetch()}>Reconnect</button>
      </div>
    );
  return <Workspace user={data} />;
}
export default function Page() {
  const [client] = useState(
    () =>
      new QueryClient({
        defaultOptions: {
          queries: {
            retry: false,
            refetchOnWindowFocus: false,
            staleTime: 15000,
          },
        },
      }),
  );
  return (
    <QueryClientProvider client={client}>
      <Session />
    </QueryClientProvider>
  );
}
