import { useEffect, useState } from "react";
import type { User } from "firebase/auth";
import {
  Alert,
  Button,
  Card,
  CardActions,
  CardContent,
  CardHeader,
  CircularProgress,
  Divider,
  List,
  ListItem,
  ListItemText,
  Stack,
  Typography,
} from "@mui/material";
import TouchAppRoundedIcon from "@mui/icons-material/TouchAppRounded";
import MemoryRoundedIcon from "@mui/icons-material/MemoryRounded";
import ListAltRoundedIcon from "@mui/icons-material/ListAltRounded";
import { doc, increment, onSnapshot, setDoc, updateDoc } from "firebase/firestore";
import { io } from "socket.io-client";
import { db } from "./firebase";

type CounterProps = {
  user: User;
};

type ComputeResult = {
  ok: boolean;
  size?: number;
  duration_ms?: number;
  checksum?: number;
  error?: string;
};

export default function Counter({ user }: CounterProps) {
  const [count, setCount] = useState<number>(0);
  const [events, setEvents] = useState<string[]>([]);
  const [isComputing, setIsComputing] = useState(false);
  const [computeMessage, setComputeMessage] = useState<string | null>(null);
  const [computeError, setComputeError] = useState<string | null>(null);
  const apiUrl = import.meta.env.VITE_API_URL;

  useEffect(() => {
    const ref = doc(db, "counts", user.uid);

    const unsubscribe = onSnapshot(
      ref,
      (snapshot) => {
        if (!snapshot.exists()) {
          setDoc(ref, { value: 0 }, { merge: true }).catch((err) => {
            console.error("Failed to initialize counter doc", err);
          });
          setCount(0);
          return;
        }
        const next = snapshot.data()?.value;
        setCount(typeof next === "number" ? next : 0);
      },
      (error) => {
        console.error("Failed to listen for counter updates", error);
      },
    );

    return () => unsubscribe();
  }, [user.uid]);

  const handleClick = async () => {
    const ref = doc(db, "counts", user.uid);
    try {
      await updateDoc(ref, { value: increment(1) });
    } catch (err) {
      await setDoc(ref, { value: 1 }, { merge: true });
      console.error("Failed to increment counter", err);
    }
  };

  const triggerCompute = async () => {
    if (!apiUrl || isComputing) {
      return;
    }

    setIsComputing(true);
    setComputeError(null);
    setComputeMessage(null);

    try {
      const token = await user.getIdToken();
      const response = await fetch(`${apiUrl}/compute`, {
        method: "POST",
        headers: { Authorization: `Bearer ${token}`, "content-type": "application/json" },
        body: JSON.stringify({ size: 256 }),
      });
      const rawBody = await response.text();
      let data: ComputeResult | null = null;
      if (rawBody) {
        try {
          data = JSON.parse(rawBody) as ComputeResult;
        } catch (parseError) {
          console.warn("Failed to parse compute response", parseError, rawBody);
        }
      }

      if (!response.ok || !data) {
        let message = data?.error;
        if (!message) {
          message = rawBody || `Request failed with status ${response.status}`;
        }
        throw new Error(message);
      }

      const durationText =
        typeof data.duration_ms === "number" ? data.duration_ms.toFixed(2) : "n/a";
      const sizeText = typeof data.size === "number" ? data.size : "n/a";
      const checksumText =
        typeof data.checksum === "number" ? data.checksum.toFixed(3) : "n/a";
      const summary = `GPU compute: size=${sizeText} duration=${durationText}ms checksum=${checksumText}`;

      setComputeMessage(summary);
      setEvents((prev) => [summary, ...prev].slice(0, 5));
    } catch (error) {
      const message = error instanceof Error ? error.message : "Failed to invoke compute endpoint";
      setComputeError(message);
      setEvents((prev) => [`GPU error: ${message}`, ...prev].slice(0, 5));
    } finally {
      setIsComputing(false);
    }
  };

  useEffect(() => {
    if (!apiUrl) return;

    const socket = io(apiUrl, { transports: ["websocket"] });
    socket.on("event", (payload: unknown) => {
      setEvents((prev) => [JSON.stringify(payload), ...prev].slice(0, 5));
    });

    return () => socket.close();
  }, [apiUrl]);

  return (
    <Card elevation={4} sx={{ borderRadius: 4 }}>
      <CardHeader
        title={<Typography variant="h5" fontWeight={700}>Click Counter</Typography>}
        subheader="Your personal count is synced with Firestore in real time."
      />
      <Divider />
      <CardContent>
        <Stack spacing={4} alignItems="center">
          <Stack spacing={1} alignItems="center">
            <Typography variant="overline" color="text.secondary">
              TOTAL CLICKS
            </Typography>
            <Typography variant="h2" fontWeight={800} color="primary">
              {count}
            </Typography>
          </Stack>
          <Stack direction={{ xs: "column", sm: "row" }} spacing={2} width="100%">
            <Button
              variant="contained"
              size="large"
              startIcon={<TouchAppRoundedIcon />}
              onClick={handleClick}
              fullWidth
            >
              Click me
            </Button>
            <Button
              variant="outlined"
              size="large"
              startIcon={
                isComputing ? <CircularProgress size={18} color="inherit" /> : <MemoryRoundedIcon />
              }
              onClick={triggerCompute}
              disabled={!apiUrl || isComputing}
              fullWidth
            >
              {isComputing ? "Running..." : "Run compute"}
            </Button>
          </Stack>
          {computeError && (
            <Alert severity="error" sx={{ width: "100%" }}>
              {computeError}
            </Alert>
          )}
          {computeMessage && (
            <Alert severity="success" sx={{ width: "100%" }}>
              {computeMessage}
            </Alert>
          )}
          {!apiUrl && (
            <Alert severity="info" sx={{ width: "100%" }}>
              Provide <code>VITE_API_URL</code> to enable the compute action and socket events.
            </Alert>
          )}
          <Stack spacing={1} width="100%">
            <Stack direction="row" spacing={1} alignItems="center">
              <ListAltRoundedIcon color="action" />
              <Typography variant="subtitle1" fontWeight={600}>
                Recent events
              </Typography>
            </Stack>
            <List dense sx={{ width: "100%", bgcolor: "background.default", borderRadius: 2 }}>
              {events.length === 0 && (
                <ListItem>
                  <ListItemText primary="No events yet. Click the button or trigger compute to see activity." />
                </ListItem>
              )}
              {events.map((event, index) => (
                <ListItem key={index} divider={index !== events.length - 1}>
                  <ListItemText
                    primaryTypographyProps={{ component: "code", sx: { wordBreak: "break-word" } }}
                    primary={event}
                  />
                </ListItem>
              ))}
            </List>
          </Stack>
        </Stack>
      </CardContent>
      <CardActions sx={{ justifyContent: "flex-end", px: 3, pb: 3 }}>
        <Typography variant="caption" color="text.secondary">
          Every click is stored under Firestore document: <code>counts/{user.uid}</code>
        </Typography>
      </CardActions>
    </Card>
  );
}
