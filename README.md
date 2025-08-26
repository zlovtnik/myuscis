# USCIS API Client

A functional OCaml REST client for the USCIS API using monadic patterns inspired by Cats in Scala.

## Features

- 🔧 **Functional Programming**: Heavy use of monads, functors, and composable operations
- 🛡️ **Type Safety**: Strong typing with comprehensive error handling
- 🔄 **Retry Logic**: Exponential backoff retry mechanism
- 💾 **Token Caching**: Automatic OAuth token caching with expiration handling
- 🎯 **Fluent API**: Builder pattern for constructing requests
- ⚡ **Async/Await**: Lwt-based asynchronous operations
- 🧪 **Composable**: Higher-order functions for combining API operations

## Architecture

The client is structured around several key modules that follow functional programming principles:

### Monad Module
- `Result_ext`: Enhanced Result monad with applicative and traverse operations
- `Option_ext`: Option monad with utility functions
- `IO`: Lwt-based IO monad for asynchronous operations

### Types Module
- `api_error`: Comprehensive error types (NetworkError, AuthError, ParseError, HttpError)
- `token_response`: OAuth token response structure
- `config`: API configuration
- `http_method`: HTTP methods enumeration
- `request`: Generic request builder type

### HTTP Client Module
- Pure functional HTTP client built on Cohttp
- Automatic Basic Auth for OAuth endpoints
- JSON parsing with error handling
- Response status code handling

### USCIS Client Module
- High-level API client with OAuth support
- Fluent request builder API
- Token caching with expiration
- Retry mechanisms with exponential backoff
- Parallel request execution

## Usage

### Basic Setup

```ocaml
open Myuscis

(* Create configuration *)
let config = Uscis_client.Client.create_config 
  ~client_id:"your_client_id"
  ~client_secret:"your_client_secret"
  ~base_url:"https://api-int.uscis.gov"
  ~timeout:30.0 
  ()

(* Get OAuth access token *)
let%lwt token_result = Uscis_client.Client.get_access_token config
```

### Using the Fluent API

```ocaml
open Uscis_client.Client.RequestBuilder

let custom_request = 
  post "/some/endpoint" my_decoder
  |> with_header "X-Custom-Header" "value"
  |> with_json_body (`Assoc [("key", `String "value")])
  |> build
```

### Error Handling with Monads

```ocaml
open Monad.Result_ext

let process_response result =
  result 
  >>= validate_response
  >>| extract_data
  >>= save_to_database
```

### Retry Logic

```ocaml
open Uscis_client.ApiOps

let robust_api_call config =
  retry_with_backoff ~max_attempts:3 ~base_delay:1.0 (fun () ->
    Uscis_client.Client.get_access_token config
  )
```

### Token Caching

```ocaml
(* Automatically caches tokens and reuses them until expiration *)
let%lwt cached_token = get_cached_access_token config
```

### Parallel Requests

```ocaml
let parallel_calls = [
  (fun () -> api_call_1 config);
  (fun () -> api_call_2 config);
  (fun () -> api_call_3 config);
]

let%lwt results = parallel_requests parallel_calls
```

## Configuration

Create a `.env` file with your USCIS API credentials:

```env
CLIENT_ID=your_client_id
CLIENT_SECRET=your_client_secret
```

## Building

```bash
# Install dependencies
opam install lwt lwt_ppx cohttp-lwt-unix yojson ppx_deriving ppx_deriving_yojson uri

# Build the library
dune build

# Run examples
dune exec examples/main.exe
```

## API Reference

### Client Configuration

```ocaml
type config = {
  base_url: string;
  client_id: string;
  client_secret: string;
  timeout: float;
}
```

### Error Types

```ocaml
type api_error = 
  | NetworkError of string
  | AuthError of string  
  | ParseError of string
  | HttpError of int * string
```

### Token Response

```ocaml
type token_response = {
  access_token: string;
  token_type: string;
  expires_in: int option;
  scope: string option;
}
```

## Functional Programming Patterns

This client showcases several functional programming concepts:

1. **Monads**: Result, Option, and IO monads for composable error handling
2. **Functors**: Map operations over wrapped values
3. **Applicatives**: Parallel composition of operations
4. **Higher-order functions**: Functions that operate on other functions
5. **Immutability**: All data structures are immutable
6. **Pure functions**: Side effects are isolated in the IO monad
7. **Composability**: Operations can be easily combined and reused

## Examples

See the `examples/` directory for comprehensive usage examples including:

- Basic OAuth token retrieval
- Fluent API usage
- Retry logic demonstration
- Token caching
- Error handling patterns

## License

MIT License
