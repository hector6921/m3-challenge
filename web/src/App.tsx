import { useEffect, useState } from "react";
import { auth } from "./firebase";
import {
  createUserWithEmailAndPassword,
  onAuthStateChanged,
  signInWithEmailAndPassword,
  signOut,
  type User,
} from "firebase/auth";
import Counter from "./Counter";
import LogoutRoundedIcon from "@mui/icons-material/LogoutRounded";
import LoginRoundedIcon from "@mui/icons-material/LoginRounded";
import PersonAddAlt1RoundedIcon from "@mui/icons-material/PersonAddAlt1Rounded";
import {
  Alert,
  AppBar,
  Box,
  Button,
  Container,
  Paper,
  Stack,
  TextField,
  Toolbar,
  Typography,
} from "@mui/material";

export default function App() {
  const [user, setUser] = useState<User | null>(null);
  const [email, setEmail] = useState("demo@example.com");
  const [password, setPassword] = useState("password123");
  const [authError, setAuthError] = useState<string | null>(null);
  const [isSubmitting, setIsSubmitting] = useState<"signIn" | "signUp" | null>(
    null,
  );

  useEffect(() => {
    const unsubscribe = onAuthStateChanged(auth, setUser);
    return unsubscribe;
  }, []);

  const handleSignIn = async () => {
    setAuthError(null);
    setIsSubmitting("signIn");
    try {
      await signInWithEmailAndPassword(auth, email, password);
    } catch (err) {
      setAuthError(err instanceof Error ? err.message : "Unable to sign in");
    } finally {
      setIsSubmitting(null);
    }
  };

  const handleSignUp = async () => {
    setAuthError(null);
    setIsSubmitting("signUp");
    try {
      await createUserWithEmailAndPassword(auth, email, password);
    } catch (err) {
      setAuthError(err instanceof Error ? err.message : "Unable to sign up");
    } finally {
      setIsSubmitting(null);
    }
  };

  const handleSignOut = () => signOut(auth);

  if (!user) {
    return (
      <Container maxWidth="sm" sx={{ py: 8 }}>
        <Paper elevation={4} sx={{ p: { xs: 3, sm: 4 } }}>
          <Stack spacing={3}>
            <Box>
              <Typography variant="h4" fontWeight={700} gutterBottom>
                Welcome back
              </Typography>
              <Typography color="text.secondary">
                Sign in with your demo credentials or create a new account to
                start tracking your personal counter.
              </Typography>
            </Box>
            {authError && <Alert severity="error">{authError}</Alert>}
            <Stack spacing={2}>
              <TextField
                label="Email"
                type="email"
                required
                value={email}
                onChange={(event) => setEmail(event.target.value)}
                autoComplete="email"
                fullWidth
              />
              <TextField
                label="Password"
                type="password"
                required
                value={password}
                onChange={(event) => setPassword(event.target.value)}
                autoComplete="current-password"
                fullWidth
              />
            </Stack>
            <Stack
              direction={{ xs: "column", sm: "row" }}
              spacing={2}
              justifyContent="center"
            >
              <Button
                variant="contained"
                size="large"
                startIcon={<LoginRoundedIcon />}
                onClick={handleSignIn}
                disabled={isSubmitting !== null}
                fullWidth
              >
                Sign In
              </Button>
              <Button
                variant="outlined"
                size="large"
                startIcon={<PersonAddAlt1RoundedIcon />}
                onClick={handleSignUp}
                disabled={isSubmitting !== null}
                fullWidth
              >
                Sign Up
              </Button>
            </Stack>
          </Stack>
        </Paper>
      </Container>
    );
  }

  return (
    <Box sx={{ minHeight: "100vh", bgcolor: "background.default" }}>
      <AppBar position="static" elevation={0} color="primary" enableColorOnDark>
        <Toolbar sx={{ justifyContent: "space-between" }}>
          <Typography variant="h6" fontWeight={600}>
            Mini Project Dashboard
          </Typography>
          <Stack direction="row" spacing={2} alignItems="center">
            <Typography variant="body2" sx={{ display: { xs: "none", sm: "block" } }}>
              {user.email}
            </Typography>
            <Button
              color="inherit"
              startIcon={<LogoutRoundedIcon />}
              onClick={handleSignOut}
            >
              Sign Out
            </Button>
          </Stack>
        </Toolbar>
      </AppBar>
      <Container maxWidth="md" sx={{ py: { xs: 4, md: 6 } }}>
        <Stack spacing={3}>
          <Paper elevation={0} sx={{ p: { xs: 3, md: 4 }, bgcolor: "background.paper" }}>
            <Typography variant="h5" fontWeight={600} gutterBottom>
              Hello, {user.displayName || user.email || "there"}
            </Typography>
            <Typography color="text.secondary">
              Track your click streak, trigger compute jobs, and watch events roll in
              below.
            </Typography>
          </Paper>
          <Counter user={user} />
        </Stack>
      </Container>
    </Box>
  );
}
