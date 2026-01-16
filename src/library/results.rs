use std::error::Error;
use std::fmt;

// wrap this complex looking error type, which is used everywhere,
// into something more simple looking. This error, FYI, is really easy to use with rayon.
pub type TreeportResult<T> = Result<T, Box<dyn std::error::Error + Send + Sync>>;

#[derive(Debug)]
pub struct TreeportError {
    description: String,
    source: Option<String>,
}

impl<T> From<TreeportError> for TreeportResult<T> {
    fn from(value: TreeportError) -> Self {
        Err(Box::new(value))
    }
}

impl From<Box<dyn Error + Send + Sync>> for TreeportError {
    fn from(value: Box<dyn Error + Send + Sync>) -> Self {
        Self {
            description: value.to_string(),
            source: None,
        }
    }
}

impl From<String> for TreeportError {
    fn from(value: String) -> Self {
        TreeportError {
            description: value,
            source: None,
        }
    }
}

impl Error for TreeportError {}

impl TreeportError {
    pub fn new<T: AsRef<str>>(description: T) -> Self {
        TreeportError {
            description: description.as_ref().to_string(),
            source: None,
        }
    }
    pub fn with_source<T: AsRef<str>, E: Error>(description: T, err: E) -> Self {
        TreeportError {
            description: description.as_ref().to_string(),
            source: Some(err.to_string()),
        }
    }
}

impl fmt::Display for TreeportError {
    fn fmt(&self, f: &mut fmt::Formatter) -> fmt::Result {
        match &self.source {
            Some(source) => {
                let description = format!("{}\nSOURCE: {}", self.description, source);
                write!(f, "{}", description)
            }
            None => {
                write!(f, "{}", self.description)
            }
        }
    }
}
