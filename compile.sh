clear && clear && ./rosalinemacos abyxstall.ros -o abyxstall.ll && clang -arch arm64 abyxstall.ll -o abyxstall && chmod +x abyxstall && rm abyxstall.ll && ./abyxstall
