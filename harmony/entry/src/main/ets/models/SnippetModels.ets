export interface SnippetItem {
  id: string;
  title: string;
  command: string;
  description: string;
}

export interface SnippetCategory {
  id: string;
  name: string;
  items: SnippetItem[];
}
